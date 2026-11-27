@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" goto usage
if not "%~2"=="" goto usage
if not defined CRESTIVELL_CERT_THUMBPRINT (
    echo Set CRESTIVELL_CERT_THUMBPRINT to the expected signing certificate fingerprint. 1>&2
    exit /b 2
)
call "%~dp0..\find-cli.cmd"
if errorlevel 1 exit /b 2
"%CRESTIVELL_CLI%" upload-sign --detached --file "%~f1" --output "%~f1.p7s"
if errorlevel 1 exit /b %errorlevel%
"%CRESTIVELL_CLI%" verify-detached --file "%~f1" --signature "%~f1.p7s"
exit /b %errorlevel%
:usage
echo Usage: sign-detached.cmd "archive.zip" 1>&2
exit /b 1
