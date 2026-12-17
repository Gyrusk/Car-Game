@echo off
cd /d "%~dp0"
set "GAME=%CD%\tools\Godot_v4.8-stable_win64.exe"
if not exist "%GAME%" set "GAME=godot.exe"
if not exist ".godot\global_script_class_cache.cfg" (
    echo Importing assets for the first launch. This may take several minutes.
    "%GAME%" --headless --path . --import
    if errorlevel 1 (
        echo Install Godot 4.8 as described in README.md.
        pause
        exit /b 1
    )
)
start "" "%GAME%" --path "%~dp0."
