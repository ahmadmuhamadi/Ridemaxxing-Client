@echo off
REM Windows entry point - see tool/dev.dart
cd /d "%~dp0"
dart tool/dev.dart %*
