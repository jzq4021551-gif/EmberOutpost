@echo off
start "" /D "%~dp0" "%~dp0EmberOutpost.exe" --windowed --resolution 1280x720 --rendering-method gl_compatibility --rendering-driver opengl3 -- --safe-window
