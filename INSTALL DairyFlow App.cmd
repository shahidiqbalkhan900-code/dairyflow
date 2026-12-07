@echo off
title DairyFlow Pro - Install App
cd /d "%~dp0"
echo Starting the local DairyFlow server...
echo Keep the server window open until the app has finished installing.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1"
if errorlevel 1 pause
