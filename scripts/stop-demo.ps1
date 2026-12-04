param(
  [switch]$StopDocker,
  [switch]$Quiet
)

$ErrorActionPreference = 'SilentlyContinue'
$rootDir = Split-Path -Parent $PSScriptRoot
$pidFile = Join-Path $rootDir '.demo-pids.json'

function Write-Info([string]$Message) {
  if (-not $Quiet) {
    Write-Host $Message -ForegroundColor Cyan
  }
}

function Stop-ProcessSafe([int]$ProcessId, [string]$Label) {
  if ($ProcessId -le 0) { return }
  $proc = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
  if ($null -ne $proc) {
    Stop-Process -Id $ProcessId -Force -ErrorAction SilentlyContinue
    Write-Info "  [STOP] $Label (PID $ProcessId)"
  }
}

Write-Info '=== FitGo Demo Stopper ==='

if (Test-Path $pidFile) {
  try {
    $saved = Get-Content $pidFile -Raw | ConvertFrom-Json
    if ($saved.backend)   { Stop-ProcessSafe -ProcessId ([int]$saved.backend)   -Label 'Backend (:4000)' }
    if ($saved.webPortal) { Stop-ProcessSafe -ProcessId ([int]$saved.webPortal) -Label 'Web Portal (:3000)' }
    if ($saved.mobileWeb) { Stop-ProcessSafe -ProcessId ([int]$saved.mobileWeb) -Label 'Mobile Web (:3001)' }
  } catch {
    Write-Info '  [WARN] Could not parse .demo-pids.json; cleaning ports directly.'
  }
  Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
}

foreach ($port in @(4000, 3000, 3001)) {
  $conns = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
  foreach ($conn in $conns) {
    if ($conn.OwningProcess -gt 0) {
      Stop-ProcessSafe -ProcessId ([int]$conn.OwningProcess) -Label "Port :$port listener"
    }
  }
}

if ($StopDocker) {
  Write-Info 'Stopping Docker containers (PostgreSQL & Redis)...'
  Push-Location $rootDir
  docker compose down | Out-Null
  Pop-Location
}

if (-not $Quiet) {
  Write-Host '[OK] Đã dừng toàn bộ dịch vụ FitGo Demo (cổng 3000, 3001, 4000 đã được giải phóng).' -ForegroundColor Green
  if (-not $StopDocker) {
    Write-Host '     (PostgreSQL & Redis trong Docker vẫn giữ chạy để lần khởi động sau siêu nhanh.)' -ForegroundColor DarkGray
  }
}
