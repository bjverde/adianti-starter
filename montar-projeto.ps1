# ──────────────────────────────────────────────────────────────────────────────
# ATENÇÃO PARA IAs E DESENVOLVEDORES / CODING AGENTS & DEVELOPERS NOTE:
#
# CODIFICAÇÃO DO ARQUIVO: UTF-8 com BOM (UTF-8-SIG / UTF-8 with BOM).
#
# ESTE ARQUIVO DEVE SER SALVO OBRIGATORIAMENTE EM UTF-8 COM BOM.
# Caso seja salvo em UTF-8 sem BOM, o Windows PowerShell 5.1 irá ler o script em ANSI,
# corrompendo acentuações e emojis/ícones (como ⚠️, 🚀, 📁, 📂, 🔗, 💡, ✅),
# o que gera erros de exibição e sintaxe (ex: "A cadeia de caracteres não tem o terminador").
# TODAS AS IAs DEVEM PRESERVAR O ENCODING UTF-8 COM BOM AO EDITAR ESTE ARQUIVO.
# ──────────────────────────────────────────────────────────────────────────────

[CmdletBinding()]
param(
    [ValidateSet('auto', 'clone', 'zip')]
    [Alias('Method')]
    [string]$Modo = 'auto',

    [switch]$comIA
)

# Força o console a utilizar UTF-8 para exibir acentuação e ícones corretamente
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$ErrorActionPreference = 'Stop'

# ──────────────────────────────────────────────
# CONFIGURAÇÕES E CONSTANTES
# ──────────────────────────────────────────────
$ProjectRoot = $PSScriptRoot
$TmpDir = Join-Path -Path $ProjectRoot -ChildPath 'tmp'
$MSG_EXEMPLO = ' Uso: .\montar-projeto.ps1 [-Modo auto|clone|zip] [-comIA]'

# ──────────────────────────────────────────────
# FUNÇÕES AUXILIARES
# ──────────────────────────────────────────────
function Write-Red    { param([string]$msg) Write-Host $msg -ForegroundColor Red }
function Write-Green  { param([string]$msg) Write-Host $msg -ForegroundColor Green }
function Write-Yellow { param([string]$msg) Write-Host $msg -ForegroundColor Yellow }
function Write-Cyan   { param([string]$msg) Write-Host $msg -ForegroundColor Cyan }

function Resolve-ExecutionMode {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('auto', 'clone', 'zip')]
        [string]$RequestedMode
    )

    $HasGit = [bool](Get-Command git -ErrorAction SilentlyContinue)

    if ($RequestedMode -eq 'auto') {
        if ($HasGit) {
            return 'clone'
        }
        return 'zip'
    }

    if ($RequestedMode -eq 'clone' -and -not $HasGit) {
        Write-Red ' ❌ Git não encontrado no PATH. Instale o Git ou execute com "-Modo zip" (ou "-Modo auto").'
        Write-Host $MSG_EXEMPLO
        exit 1
    }

    return $RequestedMode
}

function Copy-DirectoryContent {
    param(
        [Parameter(Mandatory)]
        [string]$SourceDir,

        [Parameter(Mandatory)]
        [string]$TargetDir
    )

    if (-not (Test-Path -LiteralPath $SourceDir)) {
        throw "Diretório de origem não encontrado: '$SourceDir'."
    }

    if (-not (Test-Path -LiteralPath $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }

    $Items = Get-ChildItem -LiteralPath $SourceDir -Force
    foreach ($Item in $Items) {
        if ($Item.Name -eq '.git') {
            continue
        }

        $DestPath = Join-Path -Path $TargetDir -ChildPath $Item.Name
        if ($Item.PSIsContainer) {
            Copy-DirectoryContent -SourceDir $Item.FullName -TargetDir $DestPath
        } else {
            # Preserva sempre os arquivos que já existem no destino, adicionando apenas os novos
            if (Test-Path -LiteralPath $DestPath) {
                continue
            }
            Copy-Item -LiteralPath $Item.FullName -Destination $DestPath
        }
    }
}

function Expand-ZipFast {
    param(
        [Parameter(Mandatory)]
        [string]$ZipPath,

        [Parameter(Mandatory)]
        [string]$DestinationPath
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipPath, $DestinationPath)
}

function Install-RepoViaClone {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$RepoUrl,

        [Parameter(Mandatory)]
        [string]$TargetDir,

        [Parameter(Mandatory)]
        [string]$TmpDir,

        [string]$SubPath = ''
    )

    if (-not (Test-Path -LiteralPath $TmpDir)) {
        New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null
    }

    $TempCloneDir = Join-Path -Path $TmpDir -ChildPath "$Name-clone"
    try {
        if (Test-Path -LiteralPath $TempCloneDir) {
            Remove-Item -LiteralPath $TempCloneDir -Recurse -Force
        }

        Write-Cyan "   🔗 Clonando '$RepoUrl' (--depth 1) em área temporária..."
        git clone --depth 1 --single-branch $RepoUrl $TempCloneDir
        if ($LASTEXITCODE -ne 0) {
            throw "Falha ao clonar o repositório '$RepoUrl' (código $LASTEXITCODE)."
        }

        $SourceDir = if ([string]::IsNullOrWhiteSpace($SubPath)) {
            $TempCloneDir
        } else {
            Join-Path -Path $TempCloneDir -ChildPath $SubPath
        }

        Write-Cyan "   📂 Copiando arquivos novos para '$TargetDir' (preservando existentes)..."
        Copy-DirectoryContent -SourceDir $SourceDir -TargetDir $TargetDir

        Write-Green "   ✅ Repositório '$Name' montado com sucesso em '$TargetDir'."
    } finally {
        if (Test-Path -LiteralPath $TempCloneDir) {
            Remove-Item -LiteralPath $TempCloneDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Install-RepoViaZip {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$ZipUrl,

        [Parameter(Mandatory)]
        [string]$TargetDir,

        [Parameter(Mandatory)]
        [string]$TmpDir,

        [string]$SubPath = ''
    )

    if (-not (Test-Path -LiteralPath $TmpDir)) {
        New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null
    }

    $ZipPath = Join-Path -Path $TmpDir -ChildPath "$Name.zip"
    $ExtractDir = Join-Path -Path $TmpDir -ChildPath "$Name-extract"
    $PreviousProgressPreference = $ProgressPreference

    try {
        if (Test-Path -LiteralPath $ExtractDir) {
            Remove-Item -LiteralPath $ExtractDir -Recurse -Force
        }

        # Desativa barra de progresso do PowerShell 5.1 para evitar lentidão no Invoke-WebRequest
        $ProgressPreference = 'SilentlyContinue'
        Write-Cyan "   🔗 Baixando ZIP de '$ZipUrl'..."
        Invoke-WebRequest -Uri $ZipUrl -OutFile $ZipPath -UseBasicParsing

        Write-Cyan "   📦 Descompactando '$ZipPath'..."
        Expand-ZipFast -ZipPath $ZipPath -DestinationPath $ExtractDir

        $ExtractedItems = @(Get-ChildItem -LiteralPath $ExtractDir -Force)
        $RepoRootDir = if ($ExtractedItems.Count -eq 1 -and $ExtractedItems[0].PSIsContainer) {
            $ExtractedItems[0].FullName
        } else {
            $ExtractDir
        }

        $SourceDir = if ([string]::IsNullOrWhiteSpace($SubPath)) {
            $RepoRootDir
        } else {
            Join-Path -Path $RepoRootDir -ChildPath $SubPath
        }

        Write-Cyan "   📂 Copiando arquivos novos para '$TargetDir' (preservando existentes)..."
        Copy-DirectoryContent -SourceDir $SourceDir -TargetDir $TargetDir

        Write-Green "   ✅ Repositório '$Name' montado via ZIP com sucesso em '$TargetDir'."
    } finally {
        $ProgressPreference = $PreviousProgressPreference
        if (Test-Path -LiteralPath $ExtractDir) {
            Remove-Item -LiteralPath $ExtractDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        if (Test-Path -LiteralPath $ZipPath) {
            Remove-Item -LiteralPath $ZipPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Install-ProjectRepository {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$RepoUrl,

        [Parameter(Mandatory)]
        [string]$ZipUrl,

        [Parameter(Mandatory)]
        [string]$TargetDir,

        [Parameter(Mandatory)]
        [string]$TmpDir,

        [string]$SubPath = '',

        [Parameter(Mandatory)]
        [ValidateSet('clone', 'zip')]
        [string]$ModoEfetivo,

        [int]$Step = 1,

        [int]$TotalSteps = 1
    )

    Write-Green " Etapa $Step/$TotalSteps - Montando: $Name"

    if ($ModoEfetivo -eq 'clone') {
        Install-RepoViaClone `
            -Name $Name `
            -RepoUrl $RepoUrl `
            -TargetDir $TargetDir `
            -TmpDir $TmpDir `
            -SubPath $SubPath
        return
    }

    Install-RepoViaZip `
        -Name $Name `
        -ZipUrl $ZipUrl `
        -TargetDir $TargetDir `
        -TmpDir $TmpDir `
        -SubPath $SubPath
}

# ──────────────────────────────────────────────
# LISTA DE REPOSITÓRIOS A MONTAR
# ──────────────────────────────────────────────
$ModoEfetivo = Resolve-ExecutionMode -RequestedMode $Modo
$Repositorios = @()

if ($comIA) {
    $Repositorios += @{
        Name      = 'skill-antigravity'
        RepoUrl   = 'https://github.com/bjverde/skill-antigravity.git'
        ZipUrl    = 'https://github.com/bjverde/skill-antigravity/archive/HEAD.zip'
        TargetDir = Join-Path -Path $ProjectRoot -ChildPath '.agents'
        SubPath   = ''
    }
}

$Repositorios += @{
    Name      = 'adianti-fork-template'
    RepoUrl   = 'https://github.com/bjverde/adianti-fork-template.git'
    ZipUrl    = 'https://github.com/bjverde/adianti-fork-template/archive/HEAD.zip'
    TargetDir = Join-Path -Path $ProjectRoot -ChildPath 'system'
    SubPath   = 'template'
}

# ──────────────────────────────────────────────
# INÍCIO / APRESENTAÇÃO
# ──────────────────────────────────────────────
$TIME_INICIO = Get-Date

Clear-Host

Write-Host ''
Write-Green ' 🚀 Monta ambiente do projeto Adianti Starter'
Write-Host ''
Write-Yellow ' ⚠️  Aviso Inicial:'
Write-Yellow '    Arquivos já existentes nas pastas de destino serão preservados (nenhum arquivo será substituído).'
Write-Host ''
Write-Yellow " 📁 Pasta Raiz                  : $ProjectRoot"
Write-Yellow " ⚙️  Modo (-Modo)                : $Modo (efetivo: $ModoEfetivo)"
if ($comIA) {
    Write-Yellow ' 🤖 Skills IA (-comIA)          : Sim (.agents)'
} else {
    Write-Yellow ' 🤖 Skills IA (-comIA)          : Não (use -comIA para incluir .agents)'
}
Write-Yellow " 📦 Etapas a executar           : $($Repositorios.Count)"
Write-Host ''
Write-Yellow ' 💡 Dica de Parâmetros:'
Write-Yellow '    -Modo   : auto (padrão: clone se Git existir, senão zip), clone ou zip'
Write-Yellow '    -comIA  : Inclui a pasta .agents com as skills de IA (opcional)'
Write-Host ''
Write-Host $MSG_EXEMPLO
Write-Host ''

# ──────────────────────────────────────────────
# EXECUÇÃO DAS ETAPAS
# ──────────────────────────────────────────────
$TotalSteps = $Repositorios.Count
for ($i = 0; $i -lt $TotalSteps; $i++) {
    $Repo = $Repositorios[$i]
    Install-ProjectRepository `
        -Name $Repo.Name `
        -RepoUrl $Repo.RepoUrl `
        -ZipUrl $Repo.ZipUrl `
        -TargetDir $Repo.TargetDir `
        -TmpDir $TmpDir `
        -SubPath $Repo.SubPath `
        -ModoEfetivo $ModoEfetivo `
        -Step ($i + 1) `
        -TotalSteps $TotalSteps
    Write-Host ''
}

# ──────────────────────────────────────────────
# FIM
# ──────────────────────────────────────────────
$TIME_FIM = Get-Date
$TIME_SCRIPT = [int]($TIME_FIM - $TIME_INICIO).TotalSeconds

Write-Yellow " ⏱️  O script levou $TIME_SCRIPT segundos para executar."
Write-Green  ' ✅ Finalizado !!'
Write-Host ''
