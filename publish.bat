@echo off
:: Publishes the current build into ..\Bleach-next_<version>:
::   Bleach Next.dmb, Bleach Next.rsc (and Bleach Next.dyn.rsc if there is one),
::   and the dependencies, docs, interface and config folders.
::
:: <version> is server.build_version in CONFIG (dependencies\json\config.json).
::
:: An existing folder for the same version is updated in place: files are copied over it and
:: nothing is deleted, so a server's saves, logs and keybinds there are kept.
:: Publishes what was last compiled: compile first.

setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"

:: ---------------------------------------------------------------- arguments
if "%~1"=="" goto :main
if "%~1"=="/?" goto :help
if /i "%~1"=="-h" goto :help
if /i "%~1"=="--help" goto :help
echo Unknown option: %1
echo(
call :help
exit /b 1
:main

set "PROJECT=Bleach Next"
set "CONFIG=dependencies\json\config.json"
set "FOLDERS=dependencies docs interface config"

:: ---------------------------------------------------------------- version
if not exist "%CONFIG%" (
	echo "%CONFIG%" not found.
	exit /b 1
)
call :read_version
if not defined VERSION (
	echo Could not find server.build_version in %CONFIG%.
	exit /b 1
)

set "TARGET=..\Bleach-next_%VERSION%"

:: ---------------------------------------------------------------- check
if not exist "%PROJECT%.dmb" (
	echo "%PROJECT%.dmb" not found: compile first.
	exit /b 1
)
if not exist "%PROJECT%.rsc" (
	echo "%PROJECT%.rsc" not found: compile first.
	exit /b 1
)

if exist "%TARGET%\" (
	echo Updating %TARGET% ^(version %VERSION%^): files are replaced, nothing is deleted.
) else (
	echo Publishing version %VERSION% to %TARGET%
	md "%TARGET%" || exit /b 1
)

:: ---------------------------------------------------------------- copy
for %%F in ("%PROJECT%.dmb" "%PROJECT%.rsc" "%PROJECT%.dyn.rsc") do (
	if exist "%%~F" (
		copy /b /y "%%~F" "%TARGET%\" > nul || goto :failed
		echo   %%~F
	)
)

for %%D in (%FOLDERS%) do (
	if exist "%%D\" (
		xcopy "%%D" "%TARGET%\%%D\" /e /i /y /q > nul || goto :failed
		echo   %%D\
	) else (
		echo   %%D\ not found, skipped
	)
)

echo Done.
exit /b 0

:failed
echo Copying failed.
exit /b 1


:: ---------------------------------------------------------------- :help
:help
echo(Usage: publish.bat [-h ^| --help]
echo(
echo(Copies the last compiled build into ..\Bleach-next_^<version^>:
echo(  Bleach Next.dmb, Bleach Next.rsc ^(and Bleach Next.dyn.rsc if there is one^),
echo(  and the dependencies, docs, interface and config folders.
echo(
echo(^<version^> is server.build_version in dependencies\json\config.json.
echo(
echo(If the folder already exists, files are copied over it and nothing is deleted,
echo(so a server's saves, logs and keybinds there are kept.
echo(Compile first: it publishes whatever was built last.
echo(
echo(More: docs\Build tools.md
exit /b 0


:: ---------------------------------------------------------------- :read_version
:: Sets VERSION to server.build_version in CONFIG.
:: Reads one key per line, as config.json is written: quotes, spaces, tabs and a trailing comma
:: are dropped, so the value can be a number (0.4) or a string ("0.4").
:read_version
setlocal EnableDelayedExpansion
set "in_server="
set "v="
for /f "usebackq delims=" %%L in ("%CONFIG%") do if not defined v (
	set "line=%%L"
	set "line=!line:"=!"
	set "line=!line: =!"
	set "line=!line:	=!"
	if defined in_server (
		if "!line:~0,14!"=="build_version:" (
			set "v=!line:~14!"
			if "!v:~-1!"=="," set "v=!v:~0,-1!"
			if not defined v set "v= "
		) else if not "!line:}=!"=="!line!" set "in_server="
	) else if "!line:~0,7!"=="server:" set "in_server=1"
)
if "!v!"==" " set "v="
endlocal & set "VERSION=%v%"
exit /b
