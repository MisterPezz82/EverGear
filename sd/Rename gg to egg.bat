@echo off
setlocal DisableDelayedExpansion
rem Renames every .gg game in a folder and all its subfolders to .egg. Nothing else is touched.
rem Double-click it to search the folder it sits in, or drag another folder onto it.
rem A MEGA folder at the top (the EverDrive's own) is skipped, so it is safe at the root of an SD card.
title EverGear: .gg to .egg
set "D=%~1"
if "%~1"=="" set "D=%~dp0."
pushd "%D%" 2>nul || (echo Can't open that folder. Put this file inside it and double-click it instead. & pause & exit /b 1)
echo EverGear plays .egg files. The EverDrive keeps .gg files for itself.
echo.
echo Hunting for .gg files in:
echo   "%CD%"
echo and all its subfolders...
set /a N=0, DONE=0
set "MODE=count"
call :hunt
if %N%==0 echo None found. Nothing changed. & popd & pause & exit /b 0
echo.
echo Found %N%. They will be renamed to .egg, not copied.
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
for %%F in (*.gg) do if /i "%%~xF"==".gg" call :%MODE%
if %MODE%==rename for %%F in (*.gg) do if /i "%%~xF"==".gg" if exist "%%~nF.egg" (echo Left alone, .egg already exists: "%%F") else ren "%%F" "%%~nF.egg" && set /a DONE+=1
for /d %%S in (*) do if /i not "%%S"=="MEGA" pushd "%%S" && (call :tree & popd)
exit /b 0

:tree
if %MODE%==count for /r %%F in (*.gg) do if /i "%%~xF"==".gg" set /a N+=1
if %MODE%==rename for /r %%F in (*.gg) do if /i "%%~xF"==".gg" if exist "%%~dpnF.egg" (echo Left alone, .egg already exists: "%%~nxF") else ren "%%F" "%%~nF.egg" && set /a DONE+=1
exit /b 0

:count
set /a N+=1
:rename
exit /b 0
