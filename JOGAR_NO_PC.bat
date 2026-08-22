@echo off
setlocal
cd /d "%~dp0"

set "POOL_GODOT=.tooling\godot\Godot_v4.7.1-stable_win64.exe"
if exist "%POOL_GODOT%" (
    start "Midnight Runout" "%POOL_GODOT%" --path "%CD%"
    exit /b 0
)

where godot >nul 2>nul
if %errorlevel% equ 0 (
    start "Midnight Runout" godot --path "%CD%"
    exit /b 0
)

echo Godot 4 nao foi encontrado.
echo Abra project.godot no Godot 4.7.1 e pressione F6 ou F5.
pause
