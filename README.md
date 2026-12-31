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

## Catalogue des 19 paquets

### 1. Socle & sécurité
| Paquet | Rôle |
| :--- | :--- |
| `kuilinga-keyring` | Clé publique GPG `[kuilinga]` + population automatique (`pacman-key --populate kuilinga`) |
| `kuilinga-base` | Durcissement `sysctl`, zone `firewalld` `DROP`, DNS-over-TLS, Samba SMB3 signé, SSH off, `sudo`, qualité des mots de passe, ZRAM et AppArmor |
| `kuilinga-apparmor-profiles` | Profils AppArmor pour le centre de contrôle et la suite Office native |
| `kuilinga-fonts` | Polices de l’interface et des documents |

### 2. Bureau, design & applications
| Paquet | Rôle |
| :--- | :--- |
| `kuilinga-kde-theme` | Thème Plasma 6, menu Kuilinga avec logo, dock, thème SDDM, styles Qt et Plymouth |
| `kuilinga-wallpapers` | Fonds d’écran pour Plasma et SDDM |
| `kuilinga-office` | Méta-paquet de la suite native Kuilinga Write, Kuilinga Equa, Kuilinga Prez et Okular |
| `kuilinga-office-branding` | Lanceurs, icônes et associations de fichiers pour la suite native |
| `kuilinga-control-center` | Centre de contrôle PyQt6 natif, mises à jour système et logithèque |
| `kuilinga-runerexe` | Lanceur natif Rust (Emerald Dark) et gestionnaire d’espaces Wine isolés |

### 3. Installation & session live
| Paquet | Rôle |
| :--- | :--- |
| `kuilinga-installer` | Installateur hors-ligne, dual boot GPT/EFI, LUKS2 et retrait propre après installation |
| `kuilinga-live` | Session Live, autologin SDDM et initialisation de la session — retiré après installation |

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
./scripts/build-all.sh                 # Compile les 19 paquets, suite Office comprise
BUILD_OFFICE=0 ./scripts/build-all.sh  # Exclut les trois applications natives Office
./scripts/import-wallpapers.py ../kuilinga-iso/assets-locaux/wallpapers  # Importe seulement les images numérotées Kuilinga
```

## Publication automatique (GitHub Actions + GitHub Pages)

À chaque push sur `main` ou tag `v*`, `.github/workflows/publish-repo.yml` :
1. Exécute `./scripts/quality-gate.sh` dans `archlinux:base-devel`.
2. Exige les deux secrets GPG, compile et signe les **19 paquets** et la base `kuilinga.db.tar.zst`.
3. Déploie le dépôt signé sur `https://kuilinga.github.io/kuilinga-packages/$arch`.

La release d’une application Kuilinga Office déclenche `sync-koffice.yml`, qui vérifie le SHA-256 de l’archive, met à jour le PKGBUILD correspondant, puis lance la publication signée du dépôt. Les postes installés reçoivent ensuite la mise à jour avec `sudo pacman -Syu`.
