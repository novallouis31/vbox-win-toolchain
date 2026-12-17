# vbox-win-toolchain

Chaîne d'outils Windows pour compiler VirtualBox et produire l'installateur MSI, mise en place pour le laboratoire de build VirtualBox 7.2.24.

## Contenu

| Fichier | Rôle |
|---|---|
| `Get-Toolchain.ps1` | Télécharge (sans rien installer sur l'hôte) les installeurs : VS 2022 Build Tools, Windows SDK 10, WDK 10, NASM, WiX CLI, Qt 6. |
| `Install-InVm.ps1` | À exécuter **dans** la VM Windows : installe la chaîne complète (VS Build Tools C++/ATL-MFC, SDK, WDK, NASM, WiX, Python, w64devkit). |
| `Build-InVm.ps1` | À exécuter **dans** la VM : `configure.py` puis `kmk` et `kmk packing` (MSI). |

Les binaires téléchargés (`packages/`), les outils extraits (`make/`, `openssh/`) et les artefacts (`out/`) ne sont pas versionnés.

## Prérequis

- Hôte Windows avec `winget` (téléchargement des installeurs).
- VM Windows 11 (4 vCPU, 8 Go conseillés) accessible en SSH, avec le dépôt VirtualBox dans `C:\virtualbox`.
- Espace disque : ~10 Go pour les outils, ~15 Go pour le build.

## Utilisation

```powershell
# 1. sur l'hôte : télécharger les installeurs dans .\packages\
.\Get-Toolchain.ps1

# 2. copier packages/ et les scripts dans la VM, puis dans la VM :
.\Install-InVm.ps1          # une seule fois
.\Build-InVm.ps1            # configure + build + MSI
```

Le MSI est produit dans `C:\virtualbox\out\win.amd64\release\bin\`.

## Notes

- Le build de test utilise `LocalConfig.kmk` (non versionné) pour les réglages locaux : langues limitées à `en_US`, durcissement désactivé, chemins d'outils sans espaces, signature de test.
- La documentation de la chaîne CI/CD complète se trouve dans `ci/README.md` du dépôt VirtualBox.
- Signature : `VBOX_SIGNING_MODE=test` avec un certificat auto-signé - un installeur de distribution exigerait les certificats Oracle.

## Packaging Linux

Le dossier `linux-packaging/` contient la definition nfpm (`nfpm.yaml`) et les scripts de maintenance (postinst/prerm/postrm) utilises pour produire les paquets `.deb` et `.rpm` a partir du payload de l'installeur `.run` :

```n/tmp/nfpm package -f nfpm.yaml -p deb -t VirtualBox-7.2.97_amd64.deb
/tmp/nfpm package -f nfpm.yaml -p rpm -t VirtualBox-7.2.97-1.x86_64.rpm
```n
