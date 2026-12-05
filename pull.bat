@echo off
rem Holt den neuesten Stand des Spiels von GitHub.
cd /d "%~dp0"
git fetch origin claude/focused-goldberg-xlbyz6
git checkout claude/focused-goldberg-xlbyz6
git pull origin claude/focused-goldberg-xlbyz6
echo.
echo Fertig. Jetzt in Godot neu laden (Projekt neu oeffnen oder Fokus auf das Fenster).
pause
