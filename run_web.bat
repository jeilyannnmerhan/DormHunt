@echo off
rem Starts DormHunt in Chrome on a fixed address (http://localhost:5000) with your Supabase keys.
rem A fixed port lets password-reset links come back to the app.
cd /d "%~dp0"
where flutter >nul 2>&1 || set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
call flutter run -d chrome --web-port 5000 --dart-define-from-file=env.json
pause
