#Requires -Version 5.1
param(
    [string]$Version = "latest",
    [string]$InstallDir = "$env:LOCALAPPDATA\VideoCloud"
)

$ErrorActionPreference = "Stop"
$Repo = "pericorl-tech/videocloud-release"

if ($Version -eq "latest") {
    $BaseUrl = "https://github.com/$Repo/releases/latest/download"
} else {
    $BaseUrl = "https://github.com/$Repo/releases/download/$Version"
}

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("videocloud-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir | Out-Null

try {
    $SumsPath = Join-Path $TmpDir "SHA256SUMS.txt"
    Write-Host "Descargando SHA256SUMS.txt..."
    Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/SHA256SUMS.txt" -OutFile $SumsPath

    $Line = Get-Content $SumsPath | Where-Object { $_ -match "windows-amd64\.zip$" } | Select-Object -First 1
    if (-not $Line) {
        throw "No se encontró paquete windows-amd64.zip en SHA256SUMS.txt"
    }
    $Parts = $Line -split "\s+"
    $ExpectedHash = $Parts[0].ToLowerInvariant()
    $FileName = $Parts[1]
    if ($FileName -notmatch "^[A-Za-z0-9._-]+$" -or $FileName.Contains("..")) {
        throw "Nombre de archivo inválido en SHA256SUMS.txt: $FileName"
    }

    $ZipPath = Join-Path $TmpDir $FileName
    Write-Host "Descargando $FileName..."
    Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/$FileName" -OutFile $ZipPath

    Write-Host "Verificando SHA-256..."
    $ActualHash = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        throw "Error de integridad SHA-256: esperado $ExpectedHash, obtenido $ActualHash"
    }

    Write-Host "Instalando en $InstallDir..."
    if (Test-Path $InstallDir) {
        Remove-Item -Recurse -Force $InstallDir
    }
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    Expand-Archive -Path $ZipPath -DestinationPath $InstallDir -Force

    $Exe = Join-Path $InstallDir "videocloud.exe"
    if (-not (Test-Path $Exe)) {
        throw "No se encontró videocloud.exe tras la extracción."
    }

    Write-Host "Verificando binario instalado:"
    & $Exe --version
    Write-Host "Instalación completada en: $InstallDir"
}
finally {
    if (Test-Path $TmpDir) {
        Remove-Item -Recurse -Force $TmpDir
    }
}
