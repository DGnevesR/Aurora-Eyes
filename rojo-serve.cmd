@echo off
rem Inicia a sincronizacao ao vivo do Rojo com o Roblox Studio (porta 34872).
cd /d "%~dp0"
"%~dp0tools\rojo\rojo.exe" serve default.project.json
