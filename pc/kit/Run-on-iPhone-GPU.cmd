@echo off
rem PocketGPU: run one game or app on the iPhone GPU.
rem   Drop the game's .exe (or its shortcut) onto this file, or double-click this file to choose the .exe.
rem   Run-on-iPhone-GPU.cmd "C:\Games\game.exe" [arguments for the game]
rem Only the program started from here sees the iPhone GPU. Nothing is written to the registry.
rem Only English here on purpose: a Japanese Windows reads .cmd files as Shift_JIS.
setlocal
if "%PGPU_TEST_ELEVATED%"=="1" goto is_admin
if "%PGPU_TEST_ELEVATED%"=="0" goto admin_ok
net session >nul 2>&1
if not errorlevel 1 goto is_admin
:admin_ok
if not exist "%~dp0tools\run.ps1" goto notextracted
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\run.ps1" %*
exit /b %errorlevel%
:notextracted
echo.
echo This file was opened from inside the zip, or some files are missing.
echo Right-click the zip file, choose "Extract All...", and use the files in the new folder.
echo.
if "%PGPU_NOPAUSE%"=="" pause
exit /b 1
:is_admin
echo.
echo This window is running as administrator. Windows does not pass the GPU settings to programs that run as administrator, so the phone GPU cannot be used. Close this window and double-click the file normally (do not use Run as administrator).
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; Write-Host ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('44GT44Gu44Km44Kj44Oz44OJ44Km44Gv566h55CG6ICF44Go44GX44Gm5a6f6KGM44GV44KM44Gm44GE44G+44GZ44CCV2luZG93cyDjga/nrqHnkIbogIXjgajjgZfjgabli5XjgY/jg5fjg63jgrDjg6njg6DjgasgR1BVIOOBruioreWumuOCkua4oeOBleOBquOBhOOBn+OCgeOAgeOCueODnuODm+OBriBHUFUg44KS5L2/44GI44G+44Gb44KT44CC44GT44Gu44Km44Kj44Oz44OJ44Km44KS6ZaJ44GY44Gm44CB44OV44Kh44Kk44Or44KS5pmu6YCa44Gr44OA44OW44Or44Kv44Oq44OD44Kv44GX44Gm44GP44Gg44GV44GE77yI44CM566h55CG6ICF44Go44GX44Gm5a6f6KGM44CN44Gv5L2/44KP44Gq44GE77yJ44CC')))" 2>nul
echo.
if "%PGPU_NOPAUSE%"=="" pause
exit /b 1
