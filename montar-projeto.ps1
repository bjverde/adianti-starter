# ──────────────────────────────────────────────────────────────────────────────
# ATENÇÃO PARA IAs E DESENVOLVEDORES / CODING AGENTS & DEVELOPERS NOTE:
#
# CODIFICAÇÃO DO ARQUIVO: UTF-8 com BOM (UTF-8-SIG / UTF-8 with BOM).
#
# ESTE ARQUIVO DEVE SER SALVO OBRIGATORIAMENTE EM UTF-8 COM BOM.
# Caso seja salvo em UTF-8 sem BOM, o Windows PowerShell 5.1 irá ler o script em ANSI,
# corrompendo acentuações e emojis/ícones, o que pode gerar erros de exibição e sintaxe.
# TODAS AS IAs DEVEM PRESERVAR O ENCODING UTF-8 COM BOM AO EDITAR ESTE ARQUIVO.
# ──────────────────────────────────────────────────────────────────────────────
# Script PowerShell para inicializar o projeto montando os repositórios dependentes.
# Por padrão (-Modo auto), usa git clone --depth 1 se o Git estiver instalado, ou ZIP otimizado caso contrário.
# Uso:
#   .\montar-projeto.ps1              (padrão: -Modo auto)
#   .\montar-projeto.ps1 -Modo auto
#   .\montar-projeto.ps1 -Modo clone
#   .\montar-projeto.ps1 -Modo zip
#   .\montar-projeto.ps1 -Force

[CmdletBinding()]
param(
    [ValidateSet('auto', 'clone', 'zip')]
    [Alias('Method')]
    [string]$Modo = 'auto',

    [switch]$Force
)

# Força o console a utilizar UTF-8 para exibir acentuação corretamente
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$ErrorActionPreference = 'Stop'

Clear-Host

$ProjectRoot = $PSScriptRoot
$TmpDir = Join-Path -Path $ProjectRoot -ChildPath 'tmp'

function Resolve-ExecutionMode {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('auto', 'clone', 'zip')]
        [string]$RequestedMode
    )

    $HasGit = [bool](Get-Command git -ErrorAction SilentlyContinue)

    if ($RequestedMode -eq 'auto') {
        if ($HasGit) {
            Write-Host 'Modo automático: Git detectado, utilizando clone raso (--depth 1).' -ForegroundColor Cyan
            return 'clone'
        }
        Write-Host 'Modo automático: Git não encontrado, utilizando download via ZIP otimizado.' -ForegroundColor Yellow
        return 'zip'
    }

    if ($RequestedMode -eq 'clone' -and -not $HasGit) {
        throw 'Git não encontrado no PATH. Instale o Git ou execute com "-Modo zip" (ou "-Modo auto").'
    }

    return $RequestedMode
}

function Test-DirectoryNotEmpty {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -Path $Path)) {
        return $false
    }

    return ((Get-ChildItem -Path $Path -Force | Measure-Object).Count -gt 0)
}

function Clear-TargetDirectoryIfAllowed {
    param(
        [Parameter(Mandatory)]
        [string]$TargetDir,

        [switch]$Force
    )

    if (-not (Test-DirectoryNotEmpty -Path $TargetDir)) {
        return
    }

    if ($Force) {
        Write-Host "Removendo diretório existente '$TargetDir' (-Force)..." -ForegroundColor Yellow
        Remove-Item -Path $TargetDir -Recurse -Force
        return
    }

    throw "O diretório '$TargetDir' já existe e não está vazio. Use -Force para substituir ou limpe a pasta antes de continuar."
}

function Copy-DirectoryContent {
    param(
        [Parameter(Mandatory)]
        [string]$SourceDir,

        [Parameter(Mandatory)]
        [string]$TargetDir,

        [switch]$SkipExisting
    )

    if (-not (Test-Path -Path $SourceDir)) {
        throw "Diretório de origem não encontrado: '$SourceDir'."
    }

    if (-not (Test-Path -Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }

    $Items = Get-ChildItem -Path $SourceDir -Force
    foreach ($Item in $Items) {
        if ($Item.Name -eq '.git') {
            continue
        }

        $DestPath = Join-Path -Path $TargetDir -ChildPath $Item.Name
        if ($Item.PSIsContainer) {
            Copy-DirectoryContent -SourceDir $Item.FullName -TargetDir $DestPath -SkipExisting:$SkipExisting
        } else {
            if ($SkipExisting -and (Test-Path -Path $DestPath)) {
                continue
            }
            Copy-Item -Path $Item.FullName -Destination $DestPath -Force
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

        [string]$SubPath = '',

        [switch]$SkipExisting,

        [switch]$Force
    )

    if (-not $SkipExisting) {
        Clear-TargetDirectoryIfAllowed -TargetDir $TargetDir -Force:$Force
    }

    if (-not (Test-Path -Path $TmpDir)) {
        New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null
    }

    $TempCloneDir = Join-Path -Path $TmpDir -ChildPath "$Name-clone"
    try {
        if (Test-Path -Path $TempCloneDir) {
            Remove-Item -Path $TempCloneDir -Recurse -Force
        }

        Write-Host "Clonando '$RepoUrl' (--depth 1) em área temporária..." -ForegroundColor Cyan
        git clone --depth 1 --single-branch $RepoUrl $TempCloneDir
        if ($LASTEXITCODE -ne 0) {
            throw "Falha ao clonar o repositório '$RepoUrl' (código $LASTEXITCODE)."
        }

        $SourceDir = if ([string]::IsNullOrWhiteSpace($SubPath)) {
            $TempCloneDir
        } else {
            Join-Path -Path $TempCloneDir -ChildPath $SubPath
        }

        Write-Host "Copiando arquivos para '$TargetDir'..." -ForegroundColor Cyan
        Copy-DirectoryContent -SourceDir $SourceDir -TargetDir $TargetDir -SkipExisting:$SkipExisting

        Write-Host "Repositório '$Name' montado com sucesso em '$TargetDir'." -ForegroundColor Green
    } finally {
        if (Test-Path -Path $TempCloneDir) {
            Remove-Item -Path $TempCloneDir -Recurse -Force -ErrorAction SilentlyContinue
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

        [string]$SubPath = '',

        [switch]$SkipExisting,

        [switch]$Force
    )

    if (-not $SkipExisting) {
        Clear-TargetDirectoryIfAllowed -TargetDir $TargetDir -Force:$Force
    }

    if (-not (Test-Path -Path $TmpDir)) {
        New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null
    }

    $ZipPath = Join-Path -Path $TmpDir -ChildPath "$Name.zip"
    $ExtractDir = Join-Path -Path $TmpDir -ChildPath "$Name-extract"
    $PreviousProgressPreference = $ProgressPreference

    try {
        if (Test-Path -Path $ExtractDir) {
            Remove-Item -Path $ExtractDir -Recurse -Force
        }

        # Desativa barra de progresso do PowerShell 5.1 para evitar lentidão no Invoke-WebRequest
        $ProgressPreference = 'SilentlyContinue'
        Write-Host "Baixando ZIP de '$ZipUrl'..." -ForegroundColor Cyan
        Invoke-WebRequest -Uri $ZipUrl -OutFile $ZipPath -UseBasicParsing

        Write-Host "Descompactando '$ZipPath'..." -ForegroundColor Cyan
        Expand-ZipFast -ZipPath $ZipPath -DestinationPath $ExtractDir

        $ExtractedItems = @(Get-ChildItem -Path $ExtractDir -Force)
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

        Write-Host "Copiando arquivos para '$TargetDir'..." -ForegroundColor Cyan
        Copy-DirectoryContent -SourceDir $SourceDir -TargetDir $TargetDir -SkipExisting:$SkipExisting

        Write-Host "Repositório '$Name' montado via ZIP com sucesso em '$TargetDir'." -ForegroundColor Green
    } finally {
        $ProgressPreference = $PreviousProgressPreference
        if (Test-Path -Path $ExtractDir) {
            Remove-Item -Path $ExtractDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        if (Test-Path -Path $ZipPath) {
            Remove-Item -Path $ZipPath -Force -ErrorAction SilentlyContinue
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

        [switch]$SkipExisting,

        [Parameter(Mandatory)]
        [ValidateSet('clone', 'zip')]
        [string]$ModoEfetivo,

        [switch]$Force
    )

    Write-Host "`n=== Montando: $Name ===" -ForegroundColor Magenta

    if ($ModoEfetivo -eq 'clone') {
        Install-RepoViaClone `
            -Name $Name `
            -RepoUrl $RepoUrl `
            -TargetDir $TargetDir `
            -TmpDir $TmpDir `
            -SubPath $SubPath `
            -SkipExisting:$SkipExisting `
            -Force:$Force
        return
    }

    Install-RepoViaZip `
        -Name $Name `
        -ZipUrl $ZipUrl `
        -TargetDir $TargetDir `
        -TmpDir $TmpDir `
        -SubPath $SubPath `
        -SkipExisting:$SkipExisting `
        -Force:$Force
}

$ModoEfetivo = Resolve-ExecutionMode -RequestedMode $Modo

# Lista declarativa dos repositórios que compõem o projeto
$Repositorios = @(
    @{
        Name         = 'skill-antigravity'
        RepoUrl      = 'https://github.com/bjverde/skill-antigravity.git'
        ZipUrl       = 'https://github.com/bjverde/skill-antigravity/archive/HEAD.zip'
        TargetDir    = Join-Path -Path $ProjectRoot -ChildPath '.agents'
        SubPath      = ''
        SkipExisting = $false
    },
    @{
        Name         = 'adianti-fork-template'
        RepoUrl      = 'https://github.com/bjverde/adianti-fork-template.git'
        ZipUrl       = 'https://github.com/bjverde/adianti-fork-template/archive/HEAD.zip'
        TargetDir    = Join-Path -Path $ProjectRoot -ChildPath 'system'
        SubPath      = 'template'
        SkipExisting = $true
    }
)

foreach ($Repo in $Repositorios) {
    Install-ProjectRepository `
        -Name $Repo.Name `
        -RepoUrl $Repo.RepoUrl `
        -ZipUrl $Repo.ZipUrl `
        -TargetDir $Repo.TargetDir `
        -TmpDir $TmpDir `
        -SubPath $Repo.SubPath `
        -SkipExisting:([bool]$Repo.SkipExisting) `
        -ModoEfetivo $ModoEfetivo `
        -Force:$Force
}
