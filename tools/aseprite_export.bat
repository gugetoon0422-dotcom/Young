@echo off
chcp 65001 >nul
rem Aseprite 파일의 슬라이스를 부위 PNG 로 내보낸다 (game/art/<폴더>/<부위>.png).
rem 사용: aseprite_export.bat [캐릭터 키 또는 폴더]   예: adel, karin\960   생략하면 adel
rem Aseprite 위치가 바뀌면 아래 ASE 줄만 고친다.
set "ASE=F:\시노라(SINORA)\Aseprite-v1.3.18.6-Windows-x64\Aseprite.exe"
set "KEY=%~1"
if "%KEY%"=="" set "KEY=adel"
set "DIR=%~dp0..\game\art\%KEY%"
if not exist "%ASE%" goto noase
set "FILE="
for %%f in ("%DIR%\*.aseprite") do set "FILE=%%f"
if not defined FILE goto nofile
"%ASE%" -b --split-slices "%FILE%" --save-as "%DIR%\{slice}.png"
echo.
echo 내보내기 완료: %DIR%
pause
exit /b 0
:noase
echo Aseprite 를 찾지 못했습니다: %ASE%
pause
exit /b 1
:nofile
echo Aseprite 파일이 없습니다: %DIR%
pause
exit /b 1
