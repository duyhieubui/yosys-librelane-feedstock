@echo off
setlocal
set "PATH=%BUILD_PREFIX%\Library\usr\bin;%PATH%"
"%BUILD_PREFIX%\Library\usr\bin\bash.exe" "%RECIPE_DIR%\build_windows.sh"
if errorlevel 1 exit /b 1
