@echo off
rem Create a desktop shortcut "Noblesse Rampart" that runs play.bat with the game icon.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath(\"Desktop\"); $s=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d \"Noblesse Rampart.lnk\")); $s.TargetPath=(Join-Path \"%~dp0\" \"play.bat\"); $s.WorkingDirectory=\"%~dp0\"; $s.IconLocation=(Join-Path \"%~dp0\" \"icon.ico\"); $s.WindowStyle=7; $s.Save()"
if errorlevel 1 (echo Failed to create the shortcut.) else (echo A shortcut named "Noblesse Rampart" was created on the desktop.)
pause
