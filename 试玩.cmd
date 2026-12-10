@echo off
chcp 65001 >nul
setlocal
if defined GODOT_EXE if exist "%GODOT_EXE%" goto launch
set "GODOT_EXE=D:\下载\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if exist "%GODOT_EXE%" goto launch
where godot.exe >nul 2>nul
if not errorlevel 1 (
  godot.exe --path "%~dp0."
  exit /b
)
echo 请在 Godot 项目管理器中导入本目录的 project.godot，按 F5 运行游戏。
pause
exit /b 1
:launch
start "" "%GODOT_EXE%" --path "%~dp0."
