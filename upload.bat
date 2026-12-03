@echo off
rem Noblesse Rampart: upload the changes made on this computer to GitHub.
rem Order: check for a stuck merge -> gather changes -> save them -> get the latest -> upload.
setlocal
cd /d "%~dp0"
set "BRANCH=claude/ecstatic-cori-vi3q6b"

rem --- 1. a merge that stopped half way must be fixed first ---
set "STUCK="
for /f "delims=" %%f in ('git diff --name-only --diff-filter=U 2^>nul') do set "STUCK=1"
if exist ".git\MERGE_HEAD" set "STUCK=1"
if defined STUCK (
  echo.
  echo [!] An earlier update stopped half way and is still unfinished.
  echo     Nothing was uploaded. Send the lines below to Claude:
  echo.
  git status --short
  echo.
  pause
  exit /b 1
)

rem --- 2. this must be the shared branch ---
for /f "delims=" %%b in ('git rev-parse --abbrev-ref HEAD') do set "NOW=%%b"
if not "%NOW%"=="%BRANCH%" (
  echo.
  echo [!] This folder is on "%NOW%", not on "%BRANCH%".
  echo     Nothing was uploaded. Tell Claude about this message.
  echo.
  pause
  exit /b 1
)

rem --- 3. gather and save the changes made here ---
echo [1/3] Gathering changes...
git add -A
git diff --cached --quiet
if not errorlevel 1 (
  echo       No new changes on this computer.
  goto pull
)
echo.
git status --short
echo.
git commit -q -m "Upload from the director's computer"
if errorlevel 1 (
  echo [!] Could not save the changes. Nothing was uploaded. Send the lines above to Claude.
  pause
  exit /b 1
)

:pull
rem --- 4. get what the others uploaded and combine ---
echo [2/3] Getting the latest...
git pull --no-rebase --no-edit origin %BRANCH%
if errorlevel 1 (
  echo.
  echo [!] The same file was changed here and on GitHub, so they could not be combined.
  echo     Your changes are saved on this computer but NOT uploaded yet.
  echo     Send the lines above to Claude.
  echo.
  pause
  exit /b 1
)

rem --- 5. upload ---
echo [3/3] Uploading...
git push origin HEAD:%BRANCH%
if errorlevel 1 (
  echo.
  echo [!] Upload failed. Your changes are saved on this computer. Try again in a moment,
  echo     or send the lines above to Claude.
  echo.
  pause
  exit /b 1
)
echo.
echo Done. Everything on this computer is now on GitHub.
echo.
pause
