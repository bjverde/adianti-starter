# Encoding: UTF-8 sem BOM
# Script PowerShell para inicializar o projeto obtendo as skills do Antigravity em .agents/
# Uso:
#   .\montar-projeto.ps1              (padrão: -Modo clone)
#   .\montar-projeto.ps1 -Modo clone
#   .\montar-projeto.ps1 -Modo zip
#   .\montar-projeto.ps1 -Modo zip -Force

[CmdletBinding()]
param(
    [ValidateSet('clone', 'zip')]
    [Alias('Method')]
    [string]$Modo = 'clone',

    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$RepoUrl = 'https://github.com/bjverde/skill-antigravity.git'
$ZipUrl = 'https://github.com/bjverde/skill-antigravity/archive/HEAD.zip'
$ProjectRoot = $PSScriptRoot
$TargetDir = Join-Path -Path $ProjectRoot -ChildPath '.agents'
$TmpDir = Join-Path -Path $ProjectRoot -ChildPath 'tmp'

function Test-DirectoryNotEmpty {
    param([string]$Path)
    if (-not (Test-Path -Path $Path)) {
        return $false
    }
    return ((Get-ChildItem -Path $Path -Force | Measure-Object).Count -gt 0)
}

if ($Modo -eq 'clone') {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Error 'Git não encontrado no PATH. Instale o Git ou execute com "-Modo zip".'
        exit 1
    }

    if (Test-Path -Path $TargetDir) {
        $GitDir = Join-Path -Path $TargetDir -ChildPath '.git'
        if (Test-Path -Path $GitDir) {
            Write-Host "O diretório '.agents' já existe como repositório Git. Atualizando..." -ForegroundColor Yellow
            git -C $TargetDir pull
            if ($LASTEXITCODE -ne 0) {
                Write-Error "Falha ao atualizar o repositório em '$TargetDir'."
                exit $LASTEXITCODE
            }
            Write-Host "Skills atualizadas com sucesso em '$TargetDir'." -ForegroundColor Green
            exit 0
        }

        if (Test-DirectoryNotEmpty -Path $TargetDir) {
            if ($Force) {
                Write-Host "Removendo diretório existente '$TargetDir' (-Force)..." -ForegroundColor Yellow
                Remove-Item -Path $TargetDir -Recurse -Force
            } else {
                Write-Error "O diretório '$TargetDir' já existe e não está vazio. Use -Force para substituir ou limpe a pasta antes de clonar."
                exit 1
            }
        }
    }

    Write-Host "Clonando '$RepoUrl' em '$TargetDir'..." -ForegroundColor Cyan
    git clone $RepoUrl $TargetDir
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Falha ao clonar o repositório '$RepoUrl'."
        exit $LASTEXITCODE
    }

    Write-Host "Repositório clonado com sucesso em '$TargetDir'." -ForegroundColor Green
    exit 0
}

# Modo 'zip'
if (Test-DirectoryNotEmpty -Path $TargetDir) {
    if ($Force) {
        Write-Host "Removendo diretório existente '$TargetDir' (-Force)..." -ForegroundColor Yellow
        Remove-Item -Path $TargetDir -Recurse -Force
    } else {
        Write-Error "O diretório '$TargetDir' já existe e não está vazio. Use -Force para substituir ou limpe a pasta antes de continuar."
        exit 1
    }
}

if (-not (Test-Path -Path $TmpDir)) {
    New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null
}

$ZipPath = Join-Path -Path $TmpDir -ChildPath 'skill-antigravity.zip'
$ExtractDir = Join-Path -Path $TmpDir -ChildPath 'skill-antigravity-extract'

try {
    if (Test-Path -Path $ExtractDir) {
        Remove-Item -Path $ExtractDir -Recurse -Force
    }

    Write-Host "Baixando ZIP de '$ZipUrl' para '$ZipPath'..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $ZipUrl -OutFile $ZipPath -UseBasicParsing

    Write-Host "Descompactando '$ZipPath' em '$ExtractDir'..." -ForegroundColor Cyan
    Expand-Archive -Path $ZipPath -DestinationPath $ExtractDir -Force

    $ExtractedItems = @(Get-ChildItem -Path $ExtractDir -Force)
    if ($ExtractedItems.Count -eq 1 -and $ExtractedItems[0].PSIsContainer) {
        $SourceDir = $ExtractedItems[0].FullName
    } else {
        $SourceDir = $ExtractDir
    }

    if (-not (Test-Path -Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }

    Write-Host "Movendo arquivos para '$TargetDir'..." -ForegroundColor Cyan
    Get-ChildItem -Path $SourceDir -Force | Move-Item -Destination $TargetDir -Force

    Write-Host "Skills instaladas via ZIP com sucesso em '$TargetDir'." -ForegroundColor Green
} finally {
    if (Test-Path -Path $ExtractDir) {
        Remove-Item -Path $ExtractDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -Path $ZipPath) {
        Remove-Item -Path $ZipPath -Force -ErrorAction SilentlyContinue
    }
}
