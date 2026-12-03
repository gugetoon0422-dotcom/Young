@echo off
rem Noblesse Rampart editor: update from GitHub, then open the project in the Godot editor (for animating rigs).
setlocal
cd /d "%~dp0"
echo [1/3] Updating...
rem Keep local changes (your animations, files Godot rewrites): set them aside, update, then put them back.
git pull --no-rebase --no-edit --autostash origin claude/ecstatic-cori-vi3q6b
if errorlevel 1 (
  echo.
  echo [!] Update failed. The game will start with the files you already have.
  echo     Copy the lines above and send them to Claude.
  echo.
  pause
)

rem --- find Godot: a remembered path first, then nearby folders, Downloads and Desktop (one folder deep) ---
set "GODOT="
if exist "%~dp0godot_path.txt" set /p GODOT=<"%~dp0godot_path.txt"
if defined GODOT set GODOT=%GODOT:"=%
if defined GODOT if exist "%GODOT%" if not exist "%GODOT%\" goto run
set "GODOT="
for %%r in ("%~dp0." "%~dp0.." "%~dp0..\.." "%USERPROFILE%\Downloads" "%USERPROFILE%\Desktop" "%USERPROFILE%\Documents") do call :scan "%%~r"
if defined GODOT goto remember

:ask
echo.
echo Godot was not found automatically.
echo Drag the file Godot_v4.7.2-stable_win64.exe onto this window, then press Enter.
set "GODOT="
set /p GODOT=Godot: 
if not defined GODOT goto ask
set GODOT=%GODOT:"=%
if exist "%GODOT%\" call :scan "%GODOT%"
if not exist "%GODOT%" goto ask
if exist "%GODOT%\" goto ask

:remember
>"%~dp0godot_path.txt" echo %GODOT%

:run
echo [2/3] Preparing files...
start "" /wait "%GODOT%" --headless --path "%~dp0game" --import
echo [3/3] Opening the editor...
start "" "%GODOT%" --path "%~dp0game" -e "res://rigs/karin.tscn"
exit /b 0

rem --- look for the Godot program in one folder and in the folders directly inside it ---
:scan
for %%f in ("%~1\Godot_v*win64.exe") do if not exist "%%~f\" set "GODOT=%%~f"
for /d %%d in ("%~1\*") do for %%f in ("%%~d\Godot_v*win64.exe") do if not exist "%%~f\" set "GODOT=%%~f"
exit /b 0
