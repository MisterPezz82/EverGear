@echo off
setlocal DisableDelayedExpansion
rem Renames every .egg game in a folder and all its subfolders to .gg. Nothing else is touched.
rem Double-click it to search the folder it sits in, or drag another folder onto it.
rem A MEGA folder at the top (the EverDrive's own) is skipped, so it is safe at the root of an SD card.
title EverGear: .egg to .gg
set "D=%~1"
if "%~1"=="" set "D=%~dp0."
pushd "%D%" 2>nul || (echo Can't open that folder. Put this file inside it and double-click it instead. & pause & exit /b 1)
echo This puts the original .gg names back. EverGear will not play them until they are .egg again.
echo.
echo Hunting for .egg files in:
echo   "%CD%"
echo and all its subfolders...
set /a N=0, DONE=0
set "MODE=count"
call :hunt
if %N%==0 echo None found. Nothing changed. & popd & pause & exit /b 0
echo.
echo Found %N%. They will be renamed to .gg, not copied.
echo.
set "OK="
set /p "OK=Type Y and press Enter to go ahead: "
if /i not "%OK%"=="Y" echo Nothing changed. & popd & pause & exit /b 0
set "MODE=rename"
call :hunt
set /a LEFT=N-DONE
echo.
echo Finished. %DONE% renamed, %LEFT% left alone.
popd
pause
exit /b 0

:hunt
for %%F in (*.egg) do if /i "%%~xF"==".egg" call :%MODE%
if %MODE%==rename for %%F in (*.egg) do if /i "%%~xF"==".egg" if exist "%%~nF.gg" (echo Left alone, .gg already exists: "%%F") else ren "%%F" "%%~nF.gg" && set /a DONE+=1
for /d %%S in (*) do if /i not "%%S"=="MEGA" pushd "%%S" && (call :tree & popd)
exit /b 0

:tree
if %MODE%==count for /r %%F in (*.egg) do if /i "%%~xF"==".egg" set /a N+=1
if %MODE%==rename for /r %%F in (*.egg) do if /i "%%~xF"==".egg" if exist "%%~dpnF.gg" (echo Left alone, .gg already exists: "%%~nxF") else ren "%%F" "%%~nF.gg" && set /a DONE+=1
exit /b 0

:count
set /a N+=1
:rename
exit /b 0
