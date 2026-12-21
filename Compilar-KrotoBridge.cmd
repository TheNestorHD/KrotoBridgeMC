@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build-KrotoBridge.ps1"
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" (
  echo La instalacion o compilacion fallo. Revisa el mensaje anterior.
) else (
  echo Proceso terminado. Revisa la carpeta dist.
)
pause
exit /b %RESULT%
