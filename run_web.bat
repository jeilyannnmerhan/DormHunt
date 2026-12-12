@echo off
rem Starts DormHunt at http://localhost:5000 in YOUR normal Chrome (the one with Gmail),
rem so password-reset links from the email open the app and work.
rem Keep this window open while you use the app. Press q here to stop it.
cd /d "%~dp0"
where flutter >nul 2>&1 || set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
echo Starting DormHunt... the page opens in Chrome when it is ready (first start takes a minute).
start "" cmd /c "timeout /t 25 /nobreak >nul & start http://localhost:5000"
call flutter run -d web-server --web-port 5000 --dart-define-from-file=env.json
pause
