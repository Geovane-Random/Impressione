@echo off
title Impressione - Instalador do Flutter SDK
setlocal
cd /d "%~dp0\.."

echo ================================================================
echo    Iniciando Instalador Automatizado do Flutter SDK (Windows)
echo ================================================================
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-flutter.ps1" %*
set EXIT_CODE=%ERRORLEVEL%

if %EXIT_CODE% NEQ 0 (
    echo.
    echo [ERRO] A instalacao falhou com codigo %EXIT_CODE%.
    echo Pressione qualquer tecla para fechar...
    pause >nul
) else (
    echo.
    echo Instalacao concluida. Pressione qualquer tecla para sair.
    pause >nul
)

exit /b %EXIT_CODE%
