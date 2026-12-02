@echo off
rem Create a desktop shortcut "Noblesse Rampart" that runs play.bat with the game icon.
rem The folder path is handed over through an environment variable so that spaces, Korean letters
rem and the trailing backslash in it cannot break the PowerShell command.
set "ROOT=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$r=$env:ROOT; $d=[Environment]::GetFolderPath('Desktop'); $s=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Noblesse Rampart.lnk')); $s.TargetPath=(Join-Path $r 'play.bat'); $s.WorkingDirectory=$r; $s.IconLocation=(Join-Path $r 'icon.ico'); $s.WindowStyle=7; $s.Save()"
if errorlevel 1 (echo Failed to create the shortcut.) else (echo A shortcut named "Noblesse Rampart" was created on the desktop.)
pause
