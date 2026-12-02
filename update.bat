@echo off
rem Fetch the latest version of the project from GitHub.
cd /d "%~dp0"
rem Godot rewrites some project files when it runs. Set those local changes aside so the update never gets blocked.
git stash push --include-untracked --quiet
git pull
echo.
pause
