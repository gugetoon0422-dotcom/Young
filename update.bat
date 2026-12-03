@echo off
rem Fetch the latest version of the project from GitHub.
cd /d "%~dp0"
rem Keep local changes (your animations, files Godot rewrites): set them aside, update, then put them back.
git pull --no-rebase --no-edit --autostash origin claude/ecstatic-cori-vi3q6b
if errorlevel 1 (
  echo.
  echo [!] Update failed. Nothing was changed.
  echo     Copy the lines above and send them to Claude.
  echo.
  pause
)
echo.
pause
