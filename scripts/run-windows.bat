@echo off
title Impressione - Launcher Windows
cd /d "%~dp0\.."

echo ========================================================
echo    Iniciando Impressione...
echo ========================================================

python scripts\run-windows.py %*

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Ocorreu um erro ao executar. Pressione qualquer tecla para sair.
    pause >nul
)
