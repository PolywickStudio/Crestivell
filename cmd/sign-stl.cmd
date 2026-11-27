@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" goto usage
if not "%~2"=="" goto usage
if /i not "%~x1"==".stl" goto usage
where.exe signtool.exe >nul 2>&1
if errorlevel 1 (
    echo Add Windows SDK SignTool to PATH before running this example. 1>&2
    exit /b 2
)
call "%~dp0..\find-cli.cmd"
if errorlevel 1 exit /b 2
"%CRESTIVELL_CLI%" upload-sign --file "%~f1" --output "%~dpn1.signed.stl"
if errorlevel 1 exit /b %errorlevel%
signtool.exe verify /pa /v "%~dpn1.signed.stl"
exit /b %errorlevel%
:usage
echo Usage: sign-stl.cmd "policy.stl" 1>&2
exit /b 1
