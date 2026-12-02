@echo off
rem Fetch the latest version of the project from GitHub.
cd /d "%~dp0"
git pull
echo.
pause
