@echo off
rem Abre el juego con SteamVR aunque Windows tenga elegido otro programa de realidad virtual.
setlocal
set "V="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "try { (Get-Content -Raw $env:LOCALAPPDATA\openvr\openvrpaths.vrpath | ConvertFrom-Json).runtime | Where-Object { Test-Path ($_ + '\steamxr_win64.json') } | Select-Object -First 1 } catch { }"`) do set "V=%%a"
if "%V%"=="" (
  echo No encontre SteamVR en esta PC. Instalalo desde Steam y volve a probar.
  if not "%1"=="--ver" pause
  exit /b 1
)
set "XR_RUNTIME_JSON=%V%\steamxr_win64.json"
if "%1"=="--ver" echo %XR_RUNTIME_JSON%& exit /b 0
start "" "%~dp0SuperApocalipsis.exe"
