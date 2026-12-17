<#
.SYNOPSIS
    Installe dans la VM (winserv22) la chaine de compilation VirtualBox.

.DESCRIPTION
    A executer DANS la VM, en administrateur, une fois les packages copies
    (ex. via scp dans C:\toolchain). L'hote n'est pas modifie.

    Premiere etape : build sans interface graphique (--disable-qt6), ce qui
    evite le compte Qt. L'installeur MSI est produit par `kmk packing`.

.PARAMETER PackageDir
    Repertoire contenant vs_BuildTools.exe, winsdksetup*.exe, wdksetup*.exe,
    nasm-*.exe, wix-cli-*.msi.
#>
param(
    [string]$PackageDir = 'C:\toolchain'
)

$ToolDir = 'C:\toolchain'
$ErrorActionPreference = 'Stop'
function Find-Pkg([string]$Pattern) {
    $f = Get-ChildItem $PackageDir -Filter $Pattern -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $f) { throw "package introuvable : $Pattern dans $PackageDir" }
    return $f.FullName
}
function Sleep-Exit([int]$Code, [string]$What) {
    if ($Code -notin 0, 3010) { throw "$What : code $Code" }
    Write-Host "$What : OK (code $Code)"
}

Write-Host '=== 1. Visual Studio 2022 Build Tools (C++ + ATL/MFC) ==='
$vs = Find-Pkg 'vs_BuildTools.exe'
$p = Start-Process $vs -ArgumentList @(
    '--quiet', '--wait', '--norestart',
    '--add', 'Microsoft.VisualStudio.Workload.VCTools',
    '--add', 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64',
    '--add', 'Microsoft.VisualStudio.Component.VC.ATLMFC',
    '--add', 'Microsoft.VisualStudio.Component.Windows11SDK.26100'
) -PassThru -Wait
Sleep-Exit $p.ExitCode 'VS Build Tools'

Write-Host '=== 2. Windows SDK 10 ==='
$sdk = Find-Pkg 'Windows Software Development Kit*.exe'
$p = Start-Process $sdk -ArgumentList '/quiet', '/norestart', '/features', 'OptionId.WindowsDesktopDebuggers' -PassThru -Wait
Sleep-Exit $p.ExitCode 'Windows SDK'

Write-Host '=== 3. Windows Driver Kit (WDK) ==='
$wdk = Find-Pkg 'Windows Driver Kit*.exe'
$p = Start-Process $wdk -ArgumentList '/quiet', '/norestart' -PassThru -Wait
Sleep-Exit $p.ExitCode 'WDK'

Write-Host '=== 4. NASM ==='
$nasm = Find-Pkg 'NASM*.exe'
$p = Start-Process $nasm -ArgumentList '/S' -PassThru -Wait
Sleep-Exit $p.ExitCode 'NASM'

Write-Host '=== 5. WiX CLI (installeur MSI) ==='
$wix = Find-Pkg '*wix*.msi'
$p = Start-Process msiexec.exe -ArgumentList '/i', "`"$wix`"", '/qn', '/norestart' -PassThru -Wait
Sleep-Exit $p.ExitCode 'WiX'

Write-Host '=== 6. kBuild (sous-module git du depot VirtualBox) ==='
$repo = 'C:\virtualbox'
if (Test-Path "$repo\.git") {
    Push-Location $repo
    git submodule update --init kBuild
    Pop-Location
}

Write-Host '=== 7. Python 3 ==='
$py = Find-Pkg 'python-*-amd64.exe'
$p = Start-Process $py -ArgumentList @('/quiet', 'InstallAllUsers=1', 'PrependPath=1', 'Include_test=0') -PassThru -Wait
Sleep-Exit $p.ExitCode 'Python'

Write-Host '=== 8. w64devkit (sh POSIX + make + gcc pour amorcer kBuild) ==='
$wk = Find-Pkg 'w64devkit*.exe'
$p = Start-Process $wk -ArgumentList @('-y', "-o$ToolDir") -PassThru -Wait
Sleep-Exit $p.ExitCode 'w64devkit'

Write-Host ''
Write-Host '=== Installation terminee ==='
Write-Host 'Prochaine etape (dans le depot) :'
Write-Host '  cd C:\virtualbox'
Write-Host '  python configure.py --disable-qt --disable-hardening   # ou avec Qt plus tard'
Write-Host '  kmk'
