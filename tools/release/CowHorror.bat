@echo off
rem CowHorror: downloads the newest playtest build when there is one, then starts the game.
rem The engine (39 MB) hardly ever changes: when the one here is the right one, only the game itself is downloaded.
setlocal
set "BASE=https://github.com/NuraliKuzhagaliev/CowHorror/releases/latest/download"
if defined COWHORROR_BASE set "BASE=%COWHORROR_BASE%"
set "HERE=%~dp0"
set "GAME=%HERE%CowHorror"
set "NEW=%TEMP%\cowhorror_version.txt"
set "ENGINE=%TEMP%\cowhorror_engine.txt"
set "CURL=%SystemRoot%\System32\curl.exe"

"%CURL%" -f -s -L -o "%NEW%" "%BASE%/version.txt"
if errorlevel 1 (
    echo Could not check for updates. Starting the installed game.
    goto start
)
set /p LATEST=<"%NEW%"
set "HAVE="
if exist "%GAME%\version.txt" set /p HAVE=<"%GAME%\version.txt"
if "%LATEST%"=="%HAVE%" if exist "%GAME%\CowHorror.exe" goto start

set "PACK=CowHorror_windows.zip"
set "WANT="
set "OWN="
"%CURL%" -f -s -L -o "%ENGINE%" "%BASE%/engine_windows.txt"
if errorlevel 1 goto download
set /p WANT=<"%ENGINE%"
if exist "%GAME%\engine.txt" set /p OWN=<"%GAME%\engine.txt"
if not defined OWN goto download
if "%WANT%"=="%OWN%" if exist "%GAME%\CowHorror.exe" set "PACK=CowHorror_windows_game.zip"

:download
echo Downloading version %LATEST% ...
"%CURL%" -f -L --progress-bar -o "%TEMP%\CowHorror_windows.zip" "%BASE%/%PACK%"
if errorlevel 1 (
    if "%PACK%"=="CowHorror_windows.zip" goto failed
    set "PACK=CowHorror_windows.zip"
    goto download
)
rem The zip holds one folder, CowHorror, so it unpacks next to this file.
"%SystemRoot%\System32\tar.exe" -xf "%TEMP%\CowHorror_windows.zip" -C "%HERE%."
if errorlevel 1 goto failed
copy /y "%NEW%" "%GAME%\version.txt" >nul
del "%TEMP%\CowHorror_windows.zip"

:start
if not exist "%GAME%\CowHorror.exe" goto failed
start "" /d "%GAME%" "%GAME%\CowHorror.exe"
exit /b 0

:failed
echo.
echo The update failed. Close the game if it is running, check the internet and try again.
pause
exit /b 1
