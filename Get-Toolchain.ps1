<#
.SYNOPSIS
    Telecharge (sans l'installer) la chaine de compilation Windows de VirtualBox.

.DESCRIPTION
    Les packages sont enregistres dans .\packages\ puis transferes dans la VM
    de build (winserv22). L'hote n'est pas modifie : rien n'est installe ici.

    Prerequis releves dans configure.py du depot VirtualBox :
      - Visual C++ (VS 2022 Build Tools, charge C++ + ATL/MFC)
      - Windows SDK 10
      - Windows WDK 10 (pilotes noyau)
      - Qt 6 (interface graphique ; --disable-qt pour un build sans GUI)
      - NASM >= 2.16 (prefere a YASM)
      - WiX >= 5.0 (installeur MSI)
      - Python 3 (deja present)

.EXAMPLE
    .\Get-Toolchain.ps1
#>
param(
    [string]$Destination = (Join-Path $PSScriptRoot 'packages')
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $Destination | Out-Null
Write-Host "Destination : $Destination"

# --- 1. Visual Studio 2022 Build Tools (bootstrap seulement) -----------------
$vs = Join-Path $Destination 'vs_BuildTools.exe'
if (-not (Test-Path $vs)) {
    Invoke-WebRequest -Uri 'https://aka.ms/vs/17/release/vs_BuildTools.exe' -OutFile $vs -UseBasicParsing
    Write-Host "OK  Visual Studio 2022 Build Tools bootstrap : $vs"
} else { Write-Host "SKIP vs_BuildTools.exe (deja telecharge)" }

# Charge utile a installer DANS la VM (aucune installation ici) :
#   vs_BuildTools.exe --quiet --wait --norestart `
#     --add Microsoft.VisualStudio.Workload.VCTools `
#     --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 `
#     --add Microsoft.VisualStudio.Component.VC.ATLMFC `
#     --add Microsoft.VisualStudio.Component.Windows11SDK.26100

# --- 2. Windows SDK 10 -------------------------------------------------------
$sdkId = 'Microsoft.WindowsSDK.10.0.26100'
if (-not (Get-ChildItem $Destination -Filter 'winsdksetup*' -ErrorAction SilentlyContinue)) {
    winget download --id $sdkId --download-directory $Destination `
        --accept-package-agreements --accept-source-agreements
    Write-Host "OK  Windows SDK 10 telecharge"
} else { Write-Host "SKIP Windows SDK (deja present)" }

# --- 3. Windows Driver Kit 10 (meme version que le SDK) ----------------------
$wdkId = 'Microsoft.WindowsWDK.10.0.26100'
if (-not (Get-ChildItem $Destination -Filter '*wdksetup*' -ErrorAction SilentlyContinue)) {
    winget download --id $wdkId --download-directory $Destination `
        --accept-package-agreements --accept-source-agreements
    Write-Host "OK  Windows WDK 10 telecharge"
} else { Write-Host "SKIP WDK (deja present)" }

# --- 4. NASM >= 2.16 ---------------------------------------------------------
if (-not (Get-ChildItem $Destination -Filter 'nasm-*' -ErrorAction SilentlyContinue)) {
    winget download --id NASM.NASM --download-directory $Destination `
        --accept-package-agreements --accept-source-agreements
    Write-Host "OK  NASM telecharge"
} else { Write-Host "SKIP NASM (deja present)" }

# --- 5. WiX (>= 5.0, wix.exe) ------------------------------------------------
if (-not (Get-ChildItem $Destination -Filter '*wix*' -ErrorAction SilentlyContinue)) {
    winget download --id WiXToolset.WiXCLI --download-directory $Destination `
        --accept-package-agreements --accept-source-agreements
    Write-Host "OK  WiX CLI telecharge"
} else { Write-Host "SKIP WiX (deja present)" }

# --- 6. Qt 6 (installeur en ligne) -------------------------------------------
$qt = Join-Path $Destination 'qt-online-installer-windows-x64-online.exe'
if (-not (Test-Path $qt)) {
    Invoke-WebRequest -Uri 'https://download.qt.io/official_releases/online_installers/qt-online-installer-windows-x64-online.exe' `
        -OutFile $qt -UseBasicParsing
    Write-Host "OK  Qt online installer : $qt"
} else { Write-Host "SKIP Qt (deja telecharge)" }

Write-Host ''
Write-Host 'Inventaire :'
Get-ChildItem $Destination | Select-Object Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } } |
    Format-Table -AutoSize
