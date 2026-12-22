@echo off
rem Starts the game in developer mode (docs/DEV_MODE.md): F4 free camera, F6 jumps and immortality.
rem It stands beside CowHorror.bat, next to the CowHorror folder.
setlocal
set "HERE=%~dp0"
set "GAME=%HERE%CowHorror"
if not exist "%GAME%\CowHorror.exe" (
  echo CowHorror.exe not found in "%GAME%".
  pause
  exit /b 1
)
start "" /d "%GAME%" "%GAME%\CowHorror.exe" -- --dev
