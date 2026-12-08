@echo off
setlocal

set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
if not exist "%ADB%" set "ADB=adb"
set "PORT=8080"

echo ==========================================
echo   Mo duong ham ADB Reverse (Cong %PORT%)
echo ==========================================
echo.

"%ADB%" devices
echo.
echo Dang mo adb reverse tcp:%PORT% tcp:%PORT% ...
"%ADB%" reverse tcp:%PORT% tcp:%PORT%

if errorlevel 1 goto :fail

echo.
echo [THANH CONG] Duong ham dang hoat dong:
"%ADB%" reverse --list
echo.
echo Dien thoai co the truy cap PC qua: http://localhost:%PORT%
echo.
pause
exit /b 0

:fail
echo.
echo [LOI] Khong mo duoc duong ham ADB!
echo Hay kiem tra:
echo   1. Da cam cap USB hoac bat gia lap chua.
echo   2. Da bat USB Debugging - Go loi USB tren dien thoai chua.
echo   3. Chi ket noi 1 thiet bi duy nhat.
echo.
pause
exit /b 1
