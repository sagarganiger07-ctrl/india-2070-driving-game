@echo off
setlocal
cd /d "%~dp0"
set "GODOT=%~dp0engine\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%~dp0..\tools\godot-4.8\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot 4.8 was not found.
  echo Put Godot_v4.8-stable_win64.exe in the "engine" folder next to this file.
  pause
  exit /b 1
)
if not exist ".godot\imported" (
  echo Preparing INDIA 2070 for the first run...
  "%GODOT%" --headless --path . --import
)
start "" "%GODOT%" --path .
