@echo off
setlocal EnableExtensions
rem ---------------------------------------------------------------------------
rem  Windows runner for the 6502 projects in this repo (counterpart of run.sh).
rem
rem    run.bat <file.asm> ["[[ms,keycode],...]"] [virtual-time-budget-ms]
rem    run.bat --live <file.asm>
rem
rem  Screenshot mode assembles the file, runs it headlessly and writes
rem  shot_<name>.png next to this script.  --live opens the page in your
rem  default browser so you can play it (no demo keys injected).
rem
rem  Flow is goto-based on purpose: parenthesised if-blocks mis-parse paths
rem  containing "(" or ")" (e.g. C:\Program Files (x86)\...).
rem ---------------------------------------------------------------------------
cd /d "%~dp0"

set "LIVE=0"
set "KEYS=[[1600,13],[2600,112]]"
set "BUDGET=400000"

if /i "%~1"=="--live" goto :arg_live
set "ASM=%~1"
rem second arg is keys only when it looks like keys; otherwise it is the
rem budget (run.bat file.asm 400000). cmd would split an unquoted keys
rem argument on commas anyway, so "[" is a safe discriminator.
set "ARG2=%~2"
if not "%ARG2%"=="" if "%ARG2:~0,1%"=="[" set "KEYS=%ARG2%"
if not "%ARG2%"=="" if not "%ARG2:~0,1%"=="[" set "BUDGET=%ARG2%"
if not "%~3"=="" set "BUDGET=%~3"
goto :arg_done

:arg_live
set "LIVE=1"
set "KEYS=[]"
set "ASM=%~2"

:arg_done
rem cmd splits an UNQUOTED keys argument on commas (PowerShell drops the
rem quotes you typed), so a bad budget is the first sign of that. Catch it
rem here instead of letting chrome get --virtual-time-budget=13]].
for /f "delims=0123456789" %%A in ("%BUDGET%") do goto :badbudget
if not "%ASM%"=="" goto :asm_ok
goto :usage

:asm_ok
if exist "%ASM%" goto :asm_exists
echo [run] file not found: %ASM%
exit /b 1

:asm_exists
for %%I in ("%ASM%") do set "NAME=%%~nI"

rem ---- locate Python 3 ---------------------------------------------------
rem call on every probe: a .bat shim reached without call swallows the rest
rem of this script (cmd hands control to it and never comes back).
set "PYEXE=py"
set "PYARGS=-3"
call py -3 --version >nul 2>nul
if not errorlevel 1 goto :py_ok
set "PYEXE=python3"
set "PYARGS="
call python3 --version >nul 2>nul
if not errorlevel 1 goto :py_ok
set "PYEXE=python"
call python --version >nul 2>nul
if not errorlevel 1 goto :py_ok
echo [run] Python 3 not found (tried "py -3", "python3", "python").
exit /b 1

:py_ok
rem ---- build the page ----------------------------------------------------
rem call: without it a python resolved to a .bat shim ends run.bat silently.
call "%PYEXE%" %PYARGS% build.py "%ASM%" "page_%NAME%.html" "%KEYS%"
if errorlevel 1 goto :build_failed
if exist "page_%NAME%.html" goto :build_ok
:build_failed
echo [run] build.py failed for %ASM%
exit /b 1

:build_ok
if not "%LIVE%"=="1" goto :screenshot
echo [run] opening %CD%\page_%NAME%.html
start "" "%CD%\page_%NAME%.html"
exit /b 0

:screenshot
rem ---- locate Chrome or Edge --------------------------------------------
set "CHROME=none"
if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" set "CHROME=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
if not "%CHROME%"=="none" goto :chrome_found
if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" set "CHROME=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"
if not "%CHROME%"=="none" goto :chrome_found
if exist "%LocalAppData%\Google\Chrome\Application\chrome.exe" set "CHROME=%LocalAppData%\Google\Chrome\Application\chrome.exe"
if not "%CHROME%"=="none" goto :chrome_found
if exist "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe" set "CHROME=%ProgramFiles%\Microsoft\Edge\Application\msedge.exe"
if not "%CHROME%"=="none" goto :chrome_found
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" set "CHROME=%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
if not "%CHROME%"=="none" goto :chrome_found
echo [run] Chrome or Edge not found in the usual install paths.
exit /b 1

:chrome_found
set "SHOT=%CD%\shot_%NAME%.png"
set "LOG=%TEMP%\6502projs-chrome.log"
if exist "%SHOT%" del /q "%SHOT%"
"%CHROME%" --headless --no-sandbox --disable-gpu --hide-scrollbars --window-size=560,760 --virtual-time-budget=%BUDGET% --screenshot="%SHOT%" "file:///%CD:\=/%/page_%NAME%.html" >"%LOG%" 2>&1
if exist "%SHOT%" goto :shot_ok
echo [run] Chrome failed - log follows:
type "%LOG%"
exit /b 1

:shot_ok
echo %SHOT%
exit /b 0

:badbudget
echo [run] budget must be a number, got "%BUDGET%"
echo        if you passed custom keys, quote them:
echo        run.bat ^<file.asm^> "[[1600,13],[2600,112]]" 400000
exit /b 2

:usage
echo usage: run.bat ^<file.asm^> ["[[ms,keycode],...]"] [budget-ms]
echo        run.bat --live ^<file.asm^>
exit /b 2
