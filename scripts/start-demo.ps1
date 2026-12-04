param(
  [switch]$Fast,
  [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$rootDir    = Split-Path -Parent $PSScriptRoot
$backendDir = Join-Path $rootDir 'backend'
$portalDir  = Join-Path $rootDir 'web-portal'
$mobileDir  = Join-Path $rootDir 'mobile-app'
$logsDir    = Join-Path $rootDir 'logs'
$pidFile    = Join-Path $rootDir '.demo-pids.json'

if (-not (Get-Command 'flutter' -ErrorAction SilentlyContinue)) {
  $flutterCandidates = @(
    $(if ($env:FLUTTER_ROOT) { Join-Path $env:FLUTTER_ROOT 'bin' }),
    $(if ($env:FLUTTER_HOME) { Join-Path $env:FLUTTER_HOME 'bin' }),
    (Join-Path $env:USERPROFILE 'flutter\bin'),
    (Join-Path $env:LOCALAPPDATA 'flutter\bin'),
    'C:\src\flutter\bin',
    'C:\flutter\bin',
    'D:\src\flutter\bin',
    'D:\flutter\bin'
  ) | Where-Object { $_ -and (Test-Path (Join-Path $_ 'flutter.bat')) }

  $foundFlutterBin = $flutterCandidates | Select-Object -First 1
  if ($foundFlutterBin) {
    $env:PATH = "$foundFlutterBin;$env:PATH"
  }
}

function Write-Step([string]$Title) {
  Write-Host ""
  Write-Host ">>> $Title" -ForegroundColor Cyan
}

function Assert-Tool([string]$CommandName, [string]$InstallHint) {
  if (-not (Get-Command $CommandName -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Không tìm thấy '$CommandName'. $InstallHint" -ForegroundColor Red
    exit 1
  }
}

function Test-TcpPort([string]$HostName, [int]$Port) {
  try {
    $client = New-Object System.Net.Sockets.TcpClient
    $async = $client.BeginConnect($HostName, $Port, $null, $null)
    $ok = $async.AsyncWaitHandle.WaitOne(800, $false)
    if ($ok -and $client.Connected) {
      $client.EndConnect($async)
      $client.Close()
      return $true
    }
    $client.Close()
    return $false
  } catch {
    return $false
  }
}

function Wait-HttpOk([string]$Url, [string]$Label, [int]$TimeoutSeconds = 45) {
  $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
  while ((Get-Date) -lt $deadline) {
    try {
      $resp = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 3
      if ($resp.StatusCode -eq 200) {
        Write-Host "  [READY] $Label -> $Url (200 OK)" -ForegroundColor Green
        return $true
      }
    } catch {
      Start-Sleep -Milliseconds 700
    }
  }
  Write-Host "  [FAIL] $Label không phản hồi 200 OK sau ${TimeoutSeconds}s ($Url)" -ForegroundColor Red
  return $false
}

function Open-DemoUrls([string[]]$Urls) {
  $chromeCandidates = @(
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LocalAppData\Google\Chrome\Application\chrome.exe"
  )
  $chromeExe = $chromeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1

  if ($chromeExe) {
    Start-Process -FilePath $chromeExe -ArgumentList $Urls | Out-Null
  } else {
    foreach ($u in $Urls) {
      Start-Process $u | Out-Null
    }
  }
}

Write-Host "============================================================" -ForegroundColor Green
if ($Fast) {
  Write-Host "  FITGO LIVE DEMO LAUNCHER — CHẾ ĐỘ SIÊU TỐC (-Fast)" -ForegroundColor Green
} else {
  Write-Host "  FITGO LIVE DEMO LAUNCHER — FULL BUILD & START" -ForegroundColor Green
}
Write-Host "============================================================" -ForegroundColor Green

# Step 1: Pre-check & Clean old ports
Write-Step "Bước 1/6: Kiểm tra công cụ & giải phóng cổng 4000, 3000, 3001"
Assert-Tool 'node' 'Vui lòng cài đặt Node.js LTS.'
Assert-Tool 'npm' 'Vui lòng cài đặt npm đi kèm Node.js.'
if (-not $Fast -or -not (Test-Path (Join-Path $mobileDir 'build\web\index.html'))) {
  Assert-Tool 'flutter' 'Vui lòng cài Flutter SDK và thêm thư mục flutter\bin vào PATH (hoặc đặt biến môi trường FLUTTER_ROOT).'
}

& (Join-Path $PSScriptRoot 'stop-demo.ps1') -Quiet
Start-Sleep -Milliseconds 500
New-Item -ItemType Directory -Force -Path $logsDir | Out-Null

# Step 2: Docker (PostgreSQL 16 + Redis 7)
Write-Step "Bước 2/6: Kiểm tra & khởi chạy PostgreSQL 16 + Redis 7 (Docker)"
$dbReady = $false
$dockerCmd = Get-Command 'docker' -ErrorAction SilentlyContinue
if ($dockerCmd) {
  $dockerRunning = $false
  try {
    docker info --format '{{.ServerVersion}}' 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { $dockerRunning = $true }
  } catch {
    $dockerRunning = $false
  }

  if ($dockerRunning) {
    Push-Location $rootDir
    docker compose up -d
    Pop-Location
    for ($i = 0; $i -lt 20; $i++) {
      $pgStatus = docker inspect --format '{{.State.Health.Status}}' fitgo-postgres 2>$null
      if ($pgStatus -eq 'healthy') {
        $dbReady = $true
        break
      }
      Start-Sleep -Seconds 1
    }
    if ($dbReady) {
      Write-Host "  [OK] PostgreSQL 16 (:5432) & Redis 7 (:6379) sẵn sàng." -ForegroundColor Green
    } else {
      $dbReady = Test-TcpPort '127.0.0.1' 5432
      Write-Host "  [WARN] PostgreSQL đang khởi động; trạng thái cổng 5432 = $dbReady." -ForegroundColor Yellow
    }
  } else {
    Write-Host "  [WARN] Docker Desktop chưa chạy. Hệ thống sẽ khởi động ở chế độ Graceful Fallback." -ForegroundColor Yellow
    Write-Host "         Để kết nối DB thật, hãy bật Docker Desktop rồi chạy lại start-demo-fast.bat." -ForegroundColor Yellow
  }
} else {
  Write-Host "  [WARN] Không tìm thấy Docker CLI. Kiểm tra trực tiếp cổng 5432..." -ForegroundColor Yellow
  $dbReady = Test-TcpPort '127.0.0.1' 5432
}

# Step 3: Backend (:4000)
Write-Step "Bước 3/6: Chuẩn bị & khởi chạy NestJS Backend (:4000)"
$backendEnv = Join-Path $backendDir '.env'
$backendEnvExample = Join-Path $backendDir '.env.example'
if (-not (Test-Path $backendEnv) -and (Test-Path $backendEnvExample)) {
  Copy-Item $backendEnvExample $backendEnv -Force
  Write-Host "  [INFO] Đã tự động tạo backend/.env từ .env.example." -ForegroundColor DarkGray
}

Push-Location $backendDir
if (-not (Test-Path (Join-Path $backendDir 'node_modules'))) {
  npm install
  if ($LASTEXITCODE -ne 0) { throw 'Backend npm install failed' }
}

if (-not $Fast -or -not (Test-Path (Join-Path $backendDir 'node_modules\.prisma\client'))) {
  npx prisma generate
  if ($LASTEXITCODE -ne 0) { throw 'Prisma generate failed' }
}

if ($dbReady) {
  npx prisma migrate deploy
  if ($LASTEXITCODE -ne 0) { throw 'Prisma migrate deploy failed' }
  npx prisma db seed
  if ($LASTEXITCODE -ne 0) { Write-Host "  [WARN] Prisma seed cảnh báo; tiếp tục khởi động." -ForegroundColor Yellow }
}

if (-not $Fast -or -not (Test-Path (Join-Path $backendDir 'dist\main.js'))) {
  npm run build
  if ($LASTEXITCODE -ne 0) { throw 'Backend build failed' }
}
Pop-Location

$backendProc = Start-Process -FilePath 'node' `
  -ArgumentList 'dist/main.js' `
  -WorkingDirectory $backendDir `
  -WindowStyle Hidden `
  -RedirectStandardOutput (Join-Path $logsDir 'backend.out.log') `
  -RedirectStandardError (Join-Path $logsDir 'backend.err.log') `
  -PassThru
Write-Host "  [STARTED] NestJS Backend PID=$($backendProc.Id)" -ForegroundColor Green

# Step 4: Web Portal (:3000)
Write-Step "Bước 4/6: Chuẩn bị & khởi chạy Next.js Web Portal (:3000)"
Push-Location $portalDir
if (-not (Test-Path (Join-Path $portalDir 'node_modules'))) {
  npm install
  if ($LASTEXITCODE -ne 0) { throw 'Web Portal npm install failed' }
}
if (-not $Fast -or -not (Test-Path (Join-Path $portalDir '.next\BUILD_ID'))) {
  npm run build
  if ($LASTEXITCODE -ne 0) { throw 'Web Portal build failed' }
}
Pop-Location

$portalProc = Start-Process -FilePath 'node' `
  -ArgumentList 'node_modules/next/dist/bin/next', 'start', '-p', '3000' `
  -WorkingDirectory $portalDir `
  -WindowStyle Hidden `
  -RedirectStandardOutput (Join-Path $logsDir 'web-portal.out.log') `
  -RedirectStandardError (Join-Path $logsDir 'web-portal.err.log') `
  -PassThru
Write-Host "  [STARTED] Next.js Web Portal PID=$($portalProc.Id)" -ForegroundColor Green

# Step 5: Mobile App Flutter Web (:3001)
Write-Step "Bước 5/6: Chuẩn bị & khởi chạy Flutter Mobile Web (:3001)"
$mobileIndex = Join-Path $mobileDir 'build\web\index.html'
if (-not $Fast -or -not (Test-Path $mobileIndex)) {
  Push-Location $mobileDir
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
  flutter build web --release
  if ($LASTEXITCODE -ne 0) { throw 'flutter build web --release failed' }
  Pop-Location
}

$mobileProc = Start-Process -FilePath 'node' `
  -ArgumentList 'scripts/serve-mobile-web.mjs' `
  -WorkingDirectory $rootDir `
  -WindowStyle Hidden `
  -RedirectStandardOutput (Join-Path $logsDir 'mobile-web.out.log') `
  -RedirectStandardError (Join-Path $logsDir 'mobile-web.err.log') `
  -PassThru
Write-Host "  [STARTED] Flutter Mobile Web Server PID=$($mobileProc.Id)" -ForegroundColor Green

# Persist PIDs for clean shutdown via stop-demo.bat
@{
  startedAt = (Get-Date).ToString('o')
  backend   = $backendProc.Id
  webPortal = $portalProc.Id
  mobileWeb = $mobileProc.Id
} | ConvertTo-Json | Set-Content -Path $pidFile -Encoding UTF8

# Step 6: Healthcheck Polling & Launch Browser
Write-Step "Bước 6/6: Kiểm tra Healthcheck & mở trình duyệt"
$okBackend = Wait-HttpOk -Url 'http://localhost:4000/api/v1/health' -Label 'Backend API' -TimeoutSeconds 45
$okPortal  = Wait-HttpOk -Url 'http://localhost:3000'               -Label 'Web Portal B2B' -TimeoutSeconds 45
$okMobile  = Wait-HttpOk -Url 'http://localhost:3001'               -Label 'Mobile App Web' -TimeoutSeconds 30

if (-not ($okBackend -and $okPortal -and $okMobile)) {
  Write-Host ""
  Write-Host "[ERROR] Một hoặc nhiều dịch vụ chưa sẵn sàng. Xem log trong thư mục logs\." -ForegroundColor Red
  exit 1
}

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  FITGO LIVE DEMO ĐÃ SẴN SÀNG 100%!" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  Mobile App (Hội viên) : http://localhost:3001" -ForegroundColor White
Write-Host "  Web Portal (Đối tác)  : http://localhost:3000" -ForegroundColor White
Write-Host "  Backend API Health    : http://localhost:4000/api/v1/health" -ForegroundColor White
Write-Host "  Swagger OpenAPI Docs  : http://localhost:4000/api/docs" -ForegroundColor White
Write-Host "------------------------------------------------------------" -ForegroundColor DarkGray
Write-Host "  Tài khoản Hội viên    : member@fitgo.vn      / FitGo@2026" -ForegroundColor Yellow
Write-Host "  Tài khoản Phòng Gym   : partner@fitgymq10.vn / FitGo@2026" -ForegroundColor Yellow
Write-Host "  Mã kích hoạt B2B2C    : FITGOGYM26 (+100 FitPoints)" -ForegroundColor Yellow
Write-Host "  Reset dữ liệu 1 chạm  : Nút 'Reset Demo' trên UI hoặc POST /api/v1/demo/reset" -ForegroundColor Cyan
Write-Host "  Dừng hệ thống         : Chạy stop-demo.bat" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Green

if (-not $NoBrowser) {
  Open-DemoUrls -Urls @('http://localhost:3001', 'http://localhost:3000')
}
