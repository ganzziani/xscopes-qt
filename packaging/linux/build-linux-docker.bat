@echo off
rem Builds the Linux packages (AppImage and .deb) on Windows, in the Ubuntu 22.04 container
rem described by the Dockerfile here. Needs Docker Desktop running.
rem
rem   packaging\linux\build-linux-docker.bat [--dirty]
rem
rem   QTDOCS   the Qt documentation root, for the Qt notices   [C:\Qt\Docs]
rem   OUTDIR   where the packages go                         [packaging\linux\dist]
setlocal
set "HERE=%~dp0"
for %%i in ("%HERE%..\..") do set "REPO=%%~fi"
if not defined QTDOCS set "QTDOCS=C:\Qt\Docs"
if not defined OUTDIR set "OUTDIR=%HERE%dist"
if not exist "%OUTDIR%" mkdir "%OUTDIR%"

docker build -t xscopes-linux-build "%HERE%."
if errorlevel 1 exit /b 1
docker run --rm -v "%REPO%:/src:ro" -v "%QTDOCS%:/opt/Qt/Docs:ro" -v "%OUTDIR%:/out" xscopes-linux-build %*
if errorlevel 1 exit /b 1
echo Packages in "%OUTDIR%"
