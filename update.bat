@echo off
rem Fetch the latest version of the project from GitHub.
cd /d "%~dp0"
rem Keep local changes (your animations, files Godot rewrites): set them aside, update, then put them back.
git pull --autostash
echo.
pause
