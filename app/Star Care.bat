@echo off
if not exist "%~dp0StarCare.ps1" (
  echo Klik kanan file ZIP, pilih Extract All, lalu buka file ini dari folder hasil ekstrak.
  pause
  exit /b
)
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0StarCare.ps1"
