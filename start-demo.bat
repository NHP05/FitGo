@echo off
chcp 65001 >nul
title FitGo Live Demo — Full Build & Start
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\start-demo.ps1"
if errorlevel 1 (
  echo.
  echo [FitGo] Khoi dong that bai. Vui long xem thong bao loi o tren.
  pause
)
