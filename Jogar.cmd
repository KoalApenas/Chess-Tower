@echo off
setlocal
pushd "%~dp0" || exit /b 1
if exist "tools\love-11.5-win64\love.exe" if exist "tools\stockfish\stockfish.exe" goto play
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "scripts\Setup.ps1"
if errorlevel 1 (
    echo Falha ao preparar o Chess Tower.
    pause
    popd
    exit /b 1
)
:play
start "" "tools\love-11.5-win64\love.exe" .
popd
