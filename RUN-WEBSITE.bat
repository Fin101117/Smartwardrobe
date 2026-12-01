@echo off
REM ============================================================
REM  SmartWardrobe - one-click run on your own laptop (Windows)
REM  Uses PHP's built-in server + a local SQLite database file,
REM  so there is NO MySQL setup to do. Your accounts and items
REM  are saved in data\smartwardrobe.sqlite inside this folder.
REM ============================================================
setlocal
cd /d %~dp0

REM --- Find PHP: first on the PATH, then the default XAMPP spot ---
set "PHP="
where php >nul 2>nul && set "PHP=php"
if not defined PHP if exist "C:\xampp\php\php.exe" set "PHP=C:\xampp\php\php.exe"
if not defined PHP (
  echo PHP was not found on this laptop.
  echo Install XAMPP from https://www.apachefriends.org ^(default options^),
  echo then double-click this file again.
  pause
  exit /b 1
)

REM --- Create the local database, or update it if this folder is a ---
REM --- newer version of the website. Safe to run every time: it never ---
REM --- deletes accounts or items, it only adds anything new. ---
echo Preparing the local database...
"%PHP%" tools\setup.php

set SW_DB_DRIVER=sqlite
set SW_APP_ENV=dev

echo.
echo SmartWardrobe is running at http://localhost:8000/
echo Keep this black window OPEN while you use the website.
echo Close the window to stop the website.
echo.
start "" http://localhost:8000/
"%PHP%" -S localhost:8000 -t . tools\router.php
pause
