@echo off
rem EC 27 Super Version - installer launcher (no black console window)
if exist "%~dp0tools\run_hidden.vbs" (
  start "" wscript.exe //nologo "%~dp0tools\run_hidden.vbs"
  exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0EC27_Installer.ps1"
if errorlevel 1 pause
