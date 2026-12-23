@echo off
setlocal
cd /d "%~dp0" || exit /b 1
git -c "safe.directory=%CD:\=/%" -c core.quotepath=false %*
exit /b %errorlevel%
