@echo off
rem Runs the DormHunt checks and saves everything to flutter_check_log.txt
cd /d "%~dp0"
where flutter >nul 2>&1 || set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
(
  echo === flutter pub get ===
  call flutter pub get
  echo === flutter analyze ===
  call flutter analyze
  echo === flutter test ===
  call flutter test
  echo === DONE ===
) > flutter_check_log.txt 2>&1
