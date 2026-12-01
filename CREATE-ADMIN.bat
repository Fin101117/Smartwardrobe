@echo off
REM ============================================================
REM  SmartWardrobe - create (or promote) the ADMINISTRATOR account
REM  Run this ONCE. After that, log in on the website with the
REM  email and password you enter here and you will be taken
REM  straight to the Administrator page.
REM  If the email already has a normal account, that account is
REM  promoted to administrator (its wardrobe is kept) and its
REM  password is set to the one you type here.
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

echo.
set /p ADMIN_NAME=Your full name: 
set /p ADMIN_EMAIL=Administrator email: 
set /p ADMIN_PASS=Choose a password (8+ characters, shown as you type): 
echo.

REM --- Make sure the local database exists and is up to date ---
"%PHP%" tools\setup.php

set SW_DB_DRIVER=sqlite
set SW_APP_ENV=dev
"%PHP%" tools\create_admin.php "%ADMIN_NAME%" "%ADMIN_EMAIL%" "%ADMIN_PASS%"

echo.
echo Done. Now double-click RUN-WEBSITE.bat, then log in with
echo %ADMIN_EMAIL% and the password you just chose.
pause
