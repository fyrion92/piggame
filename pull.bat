@echo off
rem Holt den neuesten Stand von GitHub. ACHTUNG: lokale Aenderungen im Projektordner werden verworfen.
cd /d "%~dp0"
git fetch origin claude/focused-goldberg-xlbyz6
git clean -f -- "*.uid"
git checkout -f -B claude/focused-goldberg-xlbyz6 origin/claude/focused-goldberg-xlbyz6
git reset --hard origin/claude/focused-goldberg-xlbyz6
echo.
echo Fertig. Godot-Projekt neu laden.
pause
