<#
.SYNOPSIS
    Build VirtualBox + MSI dans la VM Windows.

.DESCRIPTION
    A executer DANS la VM, en administrateur, apres Install-InVm.ps1.
    - Amorce kBuild (kmk) via l'environnement POSIX de w64devkit.
    - configure.py --disable-qt, puis kmk, puis kmk packing (MSI).

.PARAMETER Repo
    Depot VirtualBox dans la VM (C:\virtualbox par defaut).
.PARAMETER ToolDir
    Repertoire des outils copies dans la VM (C:\toolchain par defaut).
#>
param(
    [string]$Repo = 'C:\virtualbox',
    [string]$ToolDir = 'C:\toolchain'
)

$ErrorActionPreference = 'Stop'
function Step([string]$name) { Write-Host "=== $name ===" -ForegroundColor Cyan }
function Fail([string]$what) { throw "$what a echoue (code $LASTEXITCODE)" }

$env:KBUILD_PATH = "$Repo\kBuild\kBuild"
$env:KBUILD_HOST = 'win'
$env:KBUILD_HOST_ARCH = 'amd64'
$env:KBUILD_TARGET = 'win'
$env:KBUILD_TARGET_ARCH = 'amd64'
$env:KBUILD_TYPE = 'release'

Step '1. kmk precompile (sous-module kBuild)'
$kmk = Get-ChildItem "$Repo\kBuild\kBuild\bin\win.amd64\kmk.exe" -ErrorAction SilentlyContinue
if (-not $kmk) { $kmk = Get-ChildItem "$Repo\kBuild\kBuild\bin\win.x86\kmk.exe" -ErrorAction SilentlyContinue }
if (-not $kmk) { throw "kmk.exe introuvable sous $Repo\kBuild\kBuild\bin" }
$env:PATH = "$($kmk.DirectoryName);$env:PATH"
Write-Host "kmk : $($kmk.FullName)"

Step '2. configure.py'
Set-Location $Repo
$env:PATH = "C:\virtualbox\tools\binutils;C:\virtualbox\tools\xsltproc;C:\toolchain\winflexbison;C:\Py313;C:\NASM216;$env:PATH"; $env:BISON_PKGDATADIR = "C:\toolchain\winflexbison\data"
# Importe l'environnement MSVC (INCLUDE/LIB/PATH) comme le ferait un "Developer Command Prompt".
$vcvars = 'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat'
if (Test-Path $vcvars) {
    cmd.exe /c "call `"$vcvars`" >nul && set" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path ('env:' + $matches[1]) -Value $matches[2] }
    }
} else { Write-Host "vcvars64.bat introuvable : $vcvars" }
# La verif WDK de configure.py court-circuite si VBOX_PATH_WIN_DDK_ROOT est deja defini.
$env:VBOX_PATH_WIN_DDK_ROOT = 'C:\Program Files (x86)\Windows Kits\10'
python configure.py --disable-qt --disable-docs --with-win-sdk10-path "C:\Program Files (x86)\Windows Kits\10" --with-win-ddk-path "C:\Program Files (x86)\Windows Kits\10" --disable-win-nsis --disable-win-msi
if ($LASTEXITCODE -ne 0) { Fail 'configure.py' }

Step '3. kmk (build complet)'
& $kmk.FullName -j $env:NUMBER_OF_PROCESSORS VBoxSF_VBOX_IMPORT_CHECKER.win.amd64=
if ($LASTEXITCODE -ne 0) { Fail 'kmk' }

Step '4. kmk packing (MSI)'
& $kmk.FullName packing VBoxSF_VBOX_IMPORT_CHECKER.win.amd64=
if ($LASTEXITCODE -ne 0) { Fail 'kmk packing' }

Step 'TERMINE'
Get-ChildItem "$Repo\out" -Recurse -Include '*.msi' -ErrorAction SilentlyContinue | Select-Object FullName, Length











