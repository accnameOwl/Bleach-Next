@echo off
:: Publishes the current build into ..\Bleach-next_<version>:
::   Bleach Next.dmb, Bleach Next.rsc (and Bleach Next.dyn.rsc if there is one),
::   and the dependencies, docs, interface and config folders.
::
:: <version> is world/version, read from the `version = ...` line in SOURCE. If that is a
:: #define name (version = TEST_BUILD), the #define's value is used.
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
set "SOURCE=Bleach Next.dm"
set "FOLDERS=dependencies docs interface config"

:: ---------------------------------------------------------------- version
set "VERSION="
for /f "usebackq tokens=1,* delims==" %%A in (`findstr /c:"version" "%SOURCE%"`) do (
	for /f "tokens=1" %%N in ("%%A") do if "%%N"=="version" (
		for /f "tokens=1" %%V in ("%%B") do set "VERSION=%%~V"
	)
)
if not defined VERSION (
	echo Could not find "version = ..." in %SOURCE%.
	exit /b 1
)

:: a #define name? use its value
set "DEFINED="
for /f "usebackq tokens=1-3" %%A in (`findstr /c:"#define" "%SOURCE%"`) do (
	if "%%A"=="#define" if "%%B"=="%VERSION%" set "DEFINED=%%~C"
)
if defined DEFINED set "VERSION=%DEFINED%"

:: still a name, not a value? (versions start with a digit)
set "FIRST=%VERSION:~0,1%"
set "NUMERIC="
for %%D in (0 1 2 3 4 5 6 7 8 9) do if "%FIRST%"=="%%D" set "NUMERIC=1"
if not defined NUMERIC (
	echo world/version is "%VERSION%", which is not a #define in %SOURCE%. Can't tell the version.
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
echo(^<version^> is world/version, read from "Bleach Next.dm". If it names a #define
echo(^(version = TEST_BUILD^), the #define's value is used.
echo(
echo(If the folder already exists, files are copied over it and nothing is deleted,
echo(so a server's saves, logs and keybinds there are kept.
echo(Compile first: it publishes whatever was built last.
echo(
echo(More: docs\Build tools.md
exit /b 0
