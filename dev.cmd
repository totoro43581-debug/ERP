@echo off
setlocal
cd /d "%~dp0"
if exist flutter.local.cmd call flutter.local.cmd
where flutter >nul 2>&1 || (echo Flutter not on PATH. See README.md & exit /b 1)
call flutter --version --machine | findstr /L /C:"3.50.3" >nul || (echo Requires Flutter 3.50.3 & exit /b 1)
call flutter pub get --enforce-lockfile || exit /b 1
call flutter analyze || exit /b 1
call flutter test || exit /b 1
call flutter run -d chrome -t lib/main.dart
