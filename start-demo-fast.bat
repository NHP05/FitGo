@echo off
chcp 65001 >nul
title FitGo Live Demo — Fast Start
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\start-demo.ps1" -Fast
if errorlevel 1 (
  echo.
  echo [FitGo] Khoi dong nhanh that bai. Thu chay start-demo.bat de build day du.
  pause
)
