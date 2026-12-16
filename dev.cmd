@echo off
setlocal
cd /d "%~dp0"
if exist flutter.local.cmd call flutter.local.cmd
where flutter >nul 2>&1 || (echo Flutter not on PATH & exit /b 1)
call flutter pub get || exit /b 1
call flutter run -d chrome -t lib/main.dart
