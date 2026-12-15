@echo off
cd /D "%~dp0"
set TG_BOOTSTRAP_CACHE=%cd%
cd /D "%~1" || exit /b 1
if not exist auxmos.dll (
    echo ERROR: auxmos.dll is missing from the game checkout.
    exit /b 1
)
set CBT_BUILD_MODE=TGS
tools\build\build
