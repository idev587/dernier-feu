@echo off
title Dernier Feu
if not exist "%~dp0fichiers\installer.ps1" (
  echo.
  echo   Sors d'abord le dossier "Dernier Feu" du fichier zip :
  echo   clic droit sur le zip, puis "Extraire tout".
  echo.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fichiers\installer.ps1"
if errorlevel 1 pause
