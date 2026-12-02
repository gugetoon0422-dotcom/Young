@echo off
rem Noblesse Rampart launcher: update from GitHub, then run the game with Godot.
setlocal
cd /d "%~dp0"
echo [1/3] Updating...
rem Godot rewrites some project files when it runs. Set those local changes aside so the update never gets blocked.
git stash push --include-untracked --quiet
git pull
set "GODOT="
if exist "%~dp0godot_path.txt" set /p GODOT=<"%~dp0godot_path.txt"
if defined GODOT set GODOT=%GODOT:"=%
if not defined GODOT for %%f in ("%~dp0Godot_v*win64.exe" "%~dp0..\Godot_v*win64.exe" "%~dp0..\..\Godot_v*win64.exe" "%USERPROFILE%\Downloads\Godot_v*win64.exe" "%USERPROFILE%\Desktop\Godot_v*win64.exe") do if exist "%%~f" set "GODOT=%%~f"
if not defined GODOT goto nogodot
if not exist "%GODOT%" goto nogodot
echo [2/3] Preparing files...
start "" /wait "%GODOT%" --headless --path "%~dp0game" --import
echo [3/3] Starting the game...
start "" "%GODOT%" --path "%~dp0game"
exit /b 0
:nogodot
echo.
echo Godot was not found.
echo Create a text file named godot_path.txt in this folder and put the full path
echo of Godot_v4.7.2-stable_win64.exe in it, then run this file again.
echo.
pause
