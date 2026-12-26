<#
.SYNOPSIS
    Script de Instalação e Configuração Automatizada do Flutter SDK - Impressione 1.0 LTS.
.DESCRIPTION
    Baixa o Flutter SDK oficial (canal stable) da Google, configura permanentemente o PATH de usuário,
    habilita o suporte ao Windows Desktop e executa diagnósticos do ambiente.
.PARAMETER InstallDir
    Diretório onde o Flutter será instalado. Padrão: C:\src\flutter (ou .local-tools\flutter com -Local).
.PARAMETER Channel
    Canal do Flutter: stable, beta ou master. Padrão: stable.
.PARAMETER Local
    Se especificado, instala dentro da pasta do repositório (.local-tools\flutter).
.PARAMETER AddToPath
    Adiciona a pasta bin ao PATH permanente do usuário Windows no Registro (padrão: $true).
.PARAMETER Force
    Força nova clonagem e limpeza do diretório caso já exista.
.PARAMETER SkipDoctor
    Não executa o comando flutter doctor ao final da instalação.
.EXAMPLE
    .\install-flutter.ps1
.EXAMPLE
    .\install-flutter.ps1 -Local
.EXAMPLE
    .\install-flutter.ps1 -InstallDir "C:\src\flutter" -Channel stable
#>


[CmdletBinding()]
param (
    [Parameter(Position = 0)]
    [string]$InstallDir = "",

    [Parameter()]
    [ValidateSet("stable", "beta", "master")]
    [string]$Channel = "stable",

    [Parameter()]
    [switch]$Local = $false,

    [Parameter()]
    [switch]$AddToPath = $true,

    [Parameter()]
    [switch]$Force = $false,

    [Parameter()]
    [switch]$SkipDoctor = $false
)

$ErrorActionPreference = "Stop"

$RepositoryRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepositoryRoot

# Garante saída em UTF-8 no console Windows
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} catch {}

function Write-Step {
    param([string]$Text)
    Write-Host "`n[+] $Text" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Text)
    Write-Host "✔ $Text" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Text)
    Write-Host "⚠ $Text" -ForegroundColor Yellow
}

function Write-Failure {
    param([string]$Text)
    Write-Host "✖ $Text" -ForegroundColor Red
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Clear-Host
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "       INSTALADOR AUTOMATIZADO DO FLUTTER SDK (WINDOWS)          " -ForegroundColor Cyan
Write-Host "               Impressione 1.0 LTS / LocalSend                   " -ForegroundColor DarkCyan
Write-Host "=================================================================" -ForegroundColor Cyan

# 1. Verificar se o Flutter já está presente no PATH ou sistema
$ExistingFlutter = Get-Command flutter -ErrorAction SilentlyContinue
if ($ExistingFlutter -and -not $Force) {
    Write-Success "Flutter já encontrado no sistema em: $($ExistingFlutter.Source)"
    Write-Host ""
    & flutter --version
    Write-Host ""
    if (-not $SkipDoctor) {
        Write-Step "Executando flutter doctor..."
        & flutter doctor
    }
    Write-Host "`nPara forçar uma reinstalação limpa, execute com o parâmetro -Force." -ForegroundColor DarkGray
    exit 0
}

# 2. Determinar o diretório de destino
if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    if ($Local) {
        $TargetDir = Join-Path $ScriptDir ".local-tools\flutter"
    } else {
        # Recomendação oficial da Google para Windows: C:\src\flutter (evita permissões de Program Files)
        $DefaultGlobal = "C:\src\flutter"
        $TargetDir = $DefaultGlobal
    }
} else {
    $TargetDir = [System.IO.Path]::GetFullPath($InstallDir)
}

Write-Host "`nConfigurações de Instalação:" -ForegroundColor White
Write-Host "  • Destino: $TargetDir" -ForegroundColor Yellow
Write-Host "  • Canal:   $Channel" -ForegroundColor Yellow
Write-Host "  • No PATH: $(if ($AddToPath) {'Sim (Permanente no Usuário)'} else {'Não'})" -ForegroundColor Yellow

# 3. Verificar dependência do Git
Write-Step "Verificando Git..."
$GitCmd = Get-Command git -ErrorAction SilentlyContinue

if (-not $GitCmd) {
    Write-Warn "Git não foi encontrado no PATH!"
    $WingetCmd = Get-Command winget -ErrorAction SilentlyContinue
    if ($WingetCmd) {
        Write-Host "Deseja instalar o Git automaticamente via winget? [S/N]: " -NoNewline -ForegroundColor Yellow
        $Resp = Read-Host
        if ($Resp -match '^[sSyY]') {
            Write-Step "Instalando Git via winget..."
            winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements
            $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
            $GitCmd = Get-Command git -ErrorAction SilentlyContinue
        }
    }
    if (-not $GitCmd) {
        Write-Failure "Git é necessário para baixar o Flutter SDK."
        Write-Host "Baixe e instale o Git em: https://git-scm.com/download/win" -ForegroundColor White
        exit 1
    }
}
Write-Success "Git detectado: $(& git --version)"

# 4. Preparar pasta de destino
$FlutterBat = Join-Path $TargetDir "bin\flutter.bat"

if (Test-Path $TargetDir) {
    $GitDir = Join-Path $TargetDir ".git"
    if ((Test-Path $GitDir) -and (-not $Force)) {
        try {
            $RemoteUrl = git -C "$TargetDir" remote get-url origin 2>$null
            if ($RemoteUrl -match "flutter") {
                Write-Step "Repositório Flutter detectado em $TargetDir. Atualizando..."
                git -C "$TargetDir" fetch --depth 1 origin $Channel
                git -C "$TargetDir" checkout $Channel
                git -C "$TargetDir" pull
            } else {
                $NeedClean = $true
            }
        } catch {
            $NeedClean = $true
        }
    } else {
        $NeedClean = $true
    }

    if ($NeedClean) {
        Write-Step "Removendo pasta anterior incompleta em $TargetDir..."
        # Remove arquivos somente leitura sem travar no Windows
        Get-ChildItem -Path $TargetDir -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
            $_.Attributes = 'Normal'
        }
        Remove-Item -Path $TargetDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# 5. Clonar o SDK do Flutter
if (-not (Test-Path $FlutterBat)) {
    $ParentDir = Split-Path -Parent $TargetDir
    if (-not (Test-Path $ParentDir)) {
        New-Item -ItemType Directory -Path $ParentDir -Force | Out-Null
    }

    Write-Step "Clonando Flutter SDK ($Channel) da Google (isso pode levar alguns minutos)..."
    & git clone --depth 1 --branch $Channel https://github.com/flutter/flutter.git "$TargetDir"
    if ($LASTEXITCODE -ne 0) {
        Write-Failure "Falha ao clonar o repositório do Flutter."
        exit $LASTEXITCODE
    }
}

if (-not (Test-Path $FlutterBat)) {
    Write-Failure "O executável flutter.bat não foi encontrado em: $FlutterBat"
    exit 1
}

Write-Success "Flutter SDK clonado com sucesso em: $TargetDir"

# 6. Configurar PATH
$BinDir = Join-Path $TargetDir "bin"
if ($AddToPath) {
    Write-Step "Configurando variável de ambiente PATH do Usuário..."
    try {
        $UserPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
        $Parts = $UserPath -split ";" | Where-Object { $_ -ne "" }
        if ($Parts -notcontains $BinDir) {
            $NewUserPath = "$BinDir;$UserPath"
            [System.Environment]::SetEnvironmentVariable("Path", $NewUserPath, "User")
            Write-Success "Adicionado ao PATH permanente do Usuário: $BinDir"
        } else {
            Write-Success "O diretório $BinDir já está no PATH do Usuário."
        }
    } catch {
        Write-Warn "Não foi possível gravar no registro de variáveis: $_"
    }
}

# Atualiza PATH da sessão atual
$env:Path = "$BinDir;$env:Path"

# 7. Pré-aquecer componentes do Flutter e habilitar Windows Desktop
Write-Step "Inicializando artefatos e habilitando suporte ao Windows Desktop..."
& "$FlutterBat" config --enable-windows-desktop
& "$FlutterBat" precache --windows

# 8. Diagnóstico com flutter doctor
if (-not $SkipDoctor) {
    Write-Step "Executando flutter doctor..."
    & "$FlutterBat" doctor
}

Write-Host "`n=================================================================" -ForegroundColor Green
Write-Host "        FLUTTER SDK CONFIGURADO COM SUCESSO!                     " -ForegroundColor Green
Write-Host "=================================================================" -ForegroundColor Green
Write-Host "Localização: $TargetDir" -ForegroundColor White
Write-Host "Para usar o Flutter em novos terminais, abra uma nova janela do PowerShell ou CMD." -ForegroundColor DarkGray
Write-Host "`nPróximos passos para o Impressione:" -ForegroundColor Cyan
Write-Host "  1. Obter dependências:  cd impressione; flutter pub get" -ForegroundColor White
Write-Host "  2. Executar no Windows: python scripts/run-windows.py" -ForegroundColor White
Write-Host "  3. Ou via Flutter CLI:  cd impressione; flutter run -d windows`n" -ForegroundColor White
