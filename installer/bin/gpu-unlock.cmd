@echo off
setlocal
set "APP_ROOT=%~dp0.."
set "SCRIPT=%APP_ROOT%\tools\gpu_unlock_utility\GpuUnlockUtility.ps1"

if not exist "%SCRIPT%" (
    echo [ERROR] GpuUnlockUtility.ps1 not found at "%SCRIPT%" 1>&2
    exit /b 1
)

if "%~1"=="" (
    if exist "%APP_ROOT%\GpuUnlockUtility.exe" (
        start "" "%APP_ROOT%\GpuUnlockUtility.exe"
        exit /b 0
    )
)

if /I "%~1"=="--user" (
    if exist "%APP_ROOT%\GpuUnlockUtilityUser.exe" (
        start "" "%APP_ROOT%\GpuUnlockUtilityUser.exe"
        exit /b 0
    )
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
exit /b %errorlevel%
