@echo off
chcp 65001 >nul
title FitGo Live Demo — Stop Services
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\stop-demo.ps1"
pause
