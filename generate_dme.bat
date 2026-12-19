@echo off
:: Generates "Bleach Next.dme" from the files in the project, in the same format Dream Maker writes it.
::
::   FILE_DIR : "." first, then every folder holding a .dmi, .png or .svg, and every folder above one.
::   INCLUDE  : every .dm, .dmf and .dmm file.
::   Order    : folder by folder, files before subfolders, shorter names before longer ones
::              that start the same; names compare lowercase, character by character.
::
:: Paths in EXCLUDE (relative to this file; folders end with \) are left out of both lists.
:: Runs from anywhere: it works in the folder it is in.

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

set "DME=Bleach Next.dme"
set EXCLUDE=".git\" ".vscode\" "unit test\" "code\global\auctioneer.dm" "code\core\vfx\displacement.dm" "code\core\vfx\haze.dm" "code\core\vfx\shake.dm" "code\core\vfx\shockwave.dm" "code\core\vfx\vfx.dm"

set "ROOT=%CD%"
if not "%ROOT:~-1%"=="\" set "ROOT=%ROOT%\"
set "WORK=%TEMP%\gen_dme_%RANDOM%%RANDOM%"
md "%WORK%" || exit /b 1

:: Sort keys use two control characters, which sort before any character a name can have:
::   SEP (escape)    between folder names, so "a\b" sorts before "a b" and "a2", as a folder walk would
::   END (backspace) between a key and its path, so "a" sorts before "a\b"
for /f %%A in ('"prompt $E&for %%B in (1) do rem"') do set "SEP=%%A"
for /f %%A in ('"prompt $H&for %%B in (1) do rem"') do set "END=%%A"
set "SEP=%SEP:~0,1%"
set "END=%END:~0,1%"

:: ---------------------------------------------------------------- collect
:: code.txt and dirs.txt: one "<sort key><END><path>" line per entry
type nul > "%WORK%\code.txt"
type nul > "%WORK%\dirs.txt"

for /f "delims=" %%F in ('dir /s /b /a-d *.dm *.dmf *.dmm *.dmi *.png *.svg 2^>nul') do (
	set "abs=%%F"
	set "ext=%%~xF"
	set "folder=%%~dpF"
	set "name=%%~nxF"
	call :collect
)

:: ---------------------------------------------------------------- write
(
	echo // DM Environment file for DM_PROJECT.dme.
	echo // All manual changes should be made outside the BEGIN_ and END_ blocks.
	echo // New source code should be placed in .dm files: choose File/New --^> Code File.
	echo(
	echo // BEGIN_INTERNALS
	echo // END_INTERNALS
	echo(
	echo // BEGIN_FILE_DIR
	echo #define FILE_DIR .
	call :write_sorted "%WORK%\dirs.txt" "#define FILE_DIR " 1
	echo // END_FILE_DIR
	echo(
	echo // BEGIN_PREFERENCES
	echo #define DEBUG
	echo // END_PREFERENCES
	echo(
	echo // BEGIN_INCLUDE
	call :write_sorted "%WORK%\code.txt" "#include " 0
	echo // END_INCLUDE
	echo(
) > "%WORK%\out.txt"

:: copy, not move: the temp folder may be on another drive
copy /b /y "%WORK%\out.txt" "%DME%" > nul
if errorlevel 1 (
	echo Could not write %DME%
	rd /s /q "%WORK%"
	exit /b 1
)
rd /s /q "%WORK%"
echo Generated %DME%
exit /b 0


:: ---------------------------------------------------------------- :collect
:: Adds one file from the listing (abs, ext, folder, name) to code.txt or dirs.txt.
:collect
setlocal EnableDelayedExpansion
set "rel=!abs:%ROOT%=!"
set "reldir=!folder:%ROOT%=!"

:: excluded? ("#" marks the start, so only prefixes match)
set "probe=#!rel!"
for %%E in (%EXCLUDE%) do (
	set "ex=%%~E"
	call set "t=%%probe:#!ex!=%%"
	if /i not "!t!"=="!probe!" (endlocal & exit /b)
)

if /i "!ext!"==".dm"  goto :collect_code
if /i "!ext!"==".dmf" goto :collect_code
if /i "!ext!"==".dmm" goto :collect_code

:: an image: its folder and every folder above it go to FILE_DIR
:: (exact checks: on Windows "*.png" also matches longer extensions such as ".pngx")
set "img="
for %%X in (.dmi .png .svg) do if /i "!ext!"=="%%X" set "img=1"
if not defined img (endlocal & exit /b)
:collect_dir
if "!reldir!"=="" (endlocal & exit /b)
set "d=!reldir:~0,-1!"
call :lower key "!d:\=%SEP%!"
>> "%WORK%\dirs.txt" echo(!key!%END%!d!
for %%P in ("!ROOT!!d!") do set "reldir=%%~dpP"
set "reldir=!reldir:%ROOT%=!"
goto :collect_dir

:collect_code
:: key: folders marked "1" and the file "0", so a folder's files sort before its subfolders
set "key="
if not "!reldir!"=="" (
	set "key=1!reldir:\=%SEP%1!"
	set "key=!key:~0,-1!"
)
call :lower key "!key!0!name!"
>> "%WORK%\code.txt" echo(!key!%END%!rel!
endlocal & exit /b


:: ---------------------------------------------------------------- :write_sorted
:: :write_sorted <list> <prefix> <slashes>
:: Sorts <list> by key, skips repeated paths and writes <prefix>"<path>" (with / for \ if <slashes> is 1).
:write_sorted
setlocal DisableDelayedExpansion
set "prev="
for /f "tokens=1* delims=%END%" %%A in ('sort /L C "%~1"') do (
	set "val=%%B"
	call :write_line "%~2" %3
)
endlocal & exit /b

:write_line
setlocal EnableDelayedExpansion
if "!val!"=="!prev!" (endlocal & exit /b)
set "out="!val!""
if "%~2"=="1" set "out="!val:\=/!""
echo(%~1!out!
endlocal & set "prev=%val%"
exit /b


:: ---------------------------------------------------------------- :lower
:: :lower <var> <text>: sets <var> to <text> in lowercase. (Substitution ignores case, so A=a turns both into a.)
:lower
setlocal EnableDelayedExpansion
set "s=%~2"
for %%C in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do set "s=!s:%%C=%%C!"
endlocal & set "%~1=%s%"
exit /b


:: ---------------------------------------------------------------- :help
:help
echo(Usage: generate_dme.bat [-h ^| --help]
echo(
echo(Generates "Bleach Next.dme" from the files in the project folder, in the
echo(format Dream Maker writes it:
echo(  FILE_DIR  "." first, then every folder holding a .dmi, .png or .svg file,
echo(            and every folder above one
echo(  INCLUDE   every .dm, .dmf and .dmm file, except the paths in EXCLUDE
echo(            ^(set at the top of generate_dme.bat^)
echo(
echo(Run it after adding, moving or deleting code, maps, interface files or icon folders.
echo(The .dme is not in git: run it once after cloning, before compiling.
echo(
echo(More: docs\Build tools.md
exit /b 0
