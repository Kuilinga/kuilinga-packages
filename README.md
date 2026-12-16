# KuilingaOS Packages (`kuilinga-packages`) — Architecture v2

Monorepo officiel des paquets **KuilingaOS** conformes aux standards **Arch Linux** (FHS strict, zéro `/usr/local`, zéro fork des paquets cœur Arch, drop-ins `/etc/*.d/`, `backup=()`), compilés en `.pkg.tar.zst`, signés GPG et publiés en dépôt `pacman` sur GitHub Pages.

## Dépôt Pacman `[kuilinga]`

```ini
[kuilinga]
SigLevel = Required DatabaseRequired
Server = https://kuilinga.github.io/kuilinga-packages/$arch
```

Empreinte GPG officielle (160 bits) : `4DA78C3C7607185D48796B0B21462AC637E99DC9` (`kuilinga-keyring`).

---

## Catalogue des 14 paquets

### 1. Socle & sécurité
| Paquet | Version | Rôle |
| :--- | :--- | :--- |
| `kuilinga-keyring` | `2.0.0` | Clé publique GPG `[kuilinga]` + population automatique (`pacman-key --populate kuilinga`) |
| `kuilinga-base` | `2.1.0` | Durcissement `sysctl`, blacklist modules DMA/FS, zone `firewalld` `DROP`, `systemd-resolved` DNS-over-TLS, Samba SMB3 signé, SSH off, `08-kuilinga-wheel`, `pwquality`/`faillock`, politiques Firefox, ZRAM, AppArmor GRUB |
| `kuilinga-apparmor-profiles` | `2.0.0` | Profils AppArmor dédiés (`kuilinga-control-center`, `kuilinga-office`) en mode `complain` sûr par défaut (activables en `enforce` via `sudo aa-enforce`) |

### 2. Bureau, design & applications
| Paquet | Version | Rôle |
| :--- | :--- | :--- |
| `kuilinga-kde-theme` | `2.3.0` | Thème KDE Plasma 6 **Emerald Dark Pro Glass**, thème SDDM QML sur-mesure `kuilinga` (verre dépoli, horloge fine, fond aléatoire), `kwinrc` blur/bordures fines, polices Qt6 9 pt Regular, dock flottant 42 px, Splash QML, Plymouth |
| `kuilinga-wallpapers` | `2.1.0` | Collection officielle de fonds d'écran aléatoires (`/usr/share/wallpapers/kuilinga-collection`, utilisée par Plasma 6 + SDDM) + utilitaire `scripts/import-wallpapers.py` (conversion 4K WebP) |
| `kuilinga-office` | `10.0.0` | Moteur bureautique souverain (repackaging SHA256 vérifié de la release officielle `ONLYOFFICE/DesktopEditors`, signé `[kuilinga]`, remplace Chaotic-AUR) |
| `kuilinga-office-branding` | `2.0.3` | Lanceurs `kuilinga-{office,word,excel,powerpoint,pdf}` (XWayland + garde VM), logos SVG OnlyOffice, mode sombre/FR, MIME OpenDocument, `StartupWMClass` propre |
| `kuilinga-control-center` | `2.2.1` | Centre de Contrôle **PyQt6 natif** (sans `qt6-webengine`), mises à jour système (`pacman -Syu`), cartes unies sans artefacts QSS, logithèque + 4 méta-paquets métiers |

### 3. Installation & session live
| Paquet | Version | Rôle |
| :--- | :--- | :--- |
| `kuilinga-installer` | `2.1.0` | Installateur hors-ligne (clone squashfs, dual-boot GPT/EFI avec rollback, LUKS2 `/boot` séparé, conservation `systemd-resolved` DoT et `sudo` wheel, retrait propre via pacman) |
| `kuilinga-live` | `2.0.1` | Session Live uniquement (`kuilinga-init`, autologin SDDM, `10-kuilinga-live`, polkit live) — supprimé automatiquement à la fin de l'installation |

### 4. Méta-paquets métiers (standard Arch Linux)
Paquets légers (`arch=('any')`, dépendances uniquement, inspirés des profils métiers Parrot/Ubuntu tout en restant 100 % Arch natif) :

| Méta-paquet | Contenu | Commande |
| :--- | :--- | :--- |
| `kuilinga-meta-office` | Bureautique complète, impression CUPS, scanner SANE, correcteur FR, polices étendues | `sudo pacman -S kuilinga-meta-office` |
| `kuilinga-meta-admin` | Administration & réseau (`btop`, `nmap`, `tcpdump`, `mtr`, `wireguard-tools`, `remmina`, `keepassxc`, `rclone`, `tmux`) | `sudo pacman -S kuilinga-meta-admin` |
| `kuilinga-meta-dev` | Développement (`code`, `base-devel`, `git`, `python`, `nodejs`, `docker`, `jq`, `ripgrep`, `fd`, `shellcheck`) | `sudo pacman -S kuilinga-meta-dev` |
| `kuilinga-meta-multimedia` | Création & médias (`vlc`, `gimp`, `inkscape`, `obs-studio`, `audacity`, `ffmpeg`, codecs GStreamer) | `sudo pacman -S kuilinga-meta-multimedia` |

---

## Principes d'architecture Arch Linux respectés

1. **Zéro fork des paquets cœur Arch** : le noyau `linux`, `systemd`, `plasma-desktop`, `glibc` restent 100 % officiels Arch Linux.
2. **Conformité FHS stricte** : aucun fichier dans `/usr/local` (contrôlé par `scripts/quality-gate.sh`) ; configurations via drop-ins (`/etc/sysctl.d/`, `/etc/security/pwquality.conf.d/`, `/etc/sudoers.d/`, `/etc/default/grub.d/`).
3. **Zéro conflit de fichiers** avec les paquets amont (`pam`, `libpwquality`, `plymouth`, `sudo`, `breeze`).
4. **Mises à jour continues** : chaque amélioration passe par un bump de `pkgver` → CI build + signature GPG → `sudo pacman -Syu` sur tous les postes déployés.

## Commandes locales (Arch Linux)

```bash
./scripts/quality-gate.sh              # Syntaxe PKGBUILD, FHS, tests Python, ShellCheck, sécurité/UX
./scripts/build-all.sh                 # Compile les 13 paquets rapides dans repo/x86_64/
BUILD_OFFICE=1 ./scripts/build-all.sh  # Compile les 14 paquets dont kuilinga-office (~350 Mo)
```

## Publication automatique (GitHub Actions + GitHub Pages)

À chaque push sur `main` ou tag `v*`, `.github/workflows/publish-repo.yml` :
1. Exécute `./scripts/quality-gate.sh` dans `archlinux:base-devel`.
2. Compile et signe les **14 paquets** (dont `kuilinga-office` avec cache GitHub Actions du `.deb` amont) + `kuilinga.db.tar.zst` avec les secrets `KUILINGA_GPG_PRIVATE_KEY` et `KUILINGA_GPG_KEY_ID`.
3. Déploie le dépôt signé sur `https://kuilinga.github.io/kuilinga-packages/$arch`.

Le workflow hebdomadaire `.github/workflows/check-office-update.yml` vérifie chaque lundi la dernière release officielle `ONLYOFFICE/DesktopEditors`.
