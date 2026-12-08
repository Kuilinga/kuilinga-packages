#!/usr/bin/env bash
# Fonctions pures / testables de l'installateur KuilingaOS.
# Sourcé par kuilinga-install et par scripts/test-install-lib.sh
# Copie runtime : make/airootfs/usr/local/lib/kuilinga/install-lib.sh (doit rester IDENTIQUE).
# shellcheck shell=bash

# GUID de types de partition GPT (minuscules, comme les affiche lsblk)
KUILINGA_GUID_ESP="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
KUILINGA_GUID_MSR="e3c9e316-0b5c-4db8-817d-f92df00215ae"
KUILINGA_GUID_WINRE="de94bba4-06d1-4d40-a16a-bfd50179d6ac"

# Disque parent d'un nœud bloc (…/sda1 → /dev/sda ; nvme0n1p2 → /dev/nvme0n1)
kuilinga_disk_of() {
    local node="$1"
    node="$(readlink -f "${node}" 2>/dev/null || echo "${node}")"
    local pk
    pk="$(lsblk -no PKNAME "${node}" 2>/dev/null | head -n1 || true)"
    if [[ -n "${pk}" ]]; then
        echo "/dev/${pk}"
        return 0
    fi
    # Déjà un disque (pas de parent)
    if [[ -b "${node}" ]]; then
        echo "${node}"
        return 0
    fi
    return 1
}

# Hostname RFC-like : label DNS simple
kuilinga_valid_hostname() {
    local h="$1"
    [[ "${h}" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]]
}

# Nom d'utilisateur Linux courant (pas root)
kuilinga_valid_username() {
    local u="$1"
    [[ "${u}" =~ ^[a-z_][a-z0-9_-]*$ && "${u}" != "root" && ${#u} -le 32 ]]
}

# Mot de passe : longueur minimale
kuilinga_valid_password() {
    local p="$1"
    local min="${2:-8}"
    [[ -n "${p}" && ${#p} -ge "${min}" ]]
}

# Fuseau horaire : Zone/Ville (pas de .., pas de chemin absolu)
kuilinga_valid_timezone() {
    local tz="$1"
    [[ "${tz}" =~ ^[A-Za-z_]+(/[A-Za-z0-9_+-]+){0,2}$ ]]
}

# Préfixe de partition pour un disque
kuilinga_part_prefix() {
    local disk="$1"
    if [[ "${disk}" =~ (nvme|mmcblk|loop|nbd) ]]; then
        echo "${disk}p"
    else
        echo "${disk}"
    fi
}

# Taille swap recommandée (MiB) selon RAM (plafonnée)
kuilinga_recommend_swap_mib() {
    local ram_mib
    ram_mib="$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo 2>/dev/null || echo 2048)"
    local swap=$(( ram_mib / 2 ))
    (( swap < 1024 )) && swap=1024
    (( swap > 8192 )) && swap=8192
    echo "${swap}"
}

# True si disk_path est le même device que boot_source (après normalisation)
kuilinga_same_disk() {
    local disk="$1" other="$2"
    disk="$(readlink -f "${disk}" 2>/dev/null || echo "${disk}")"
    other="$(readlink -f "${other}" 2>/dev/null || echo "${other}")"
    [[ -n "${disk}" && -n "${other}" && "${disk}" == "${other}" ]]
}

# ── Analyse du disque (entrée texte → testable sans disque réel) ─────────────
# Entrée sur stdin : une partition par ligne, 3 colonnes « NOM FSTYPE PARTTYPE »,
# valeur vide remplacée par « none » (voir kuilinga_describe_parts dans l'installateur).

# Première partition EFI System (ESP) trouvée → affiche son nom
kuilinga_find_esp() {
    awk -v guid="${KUILINGA_GUID_ESP}" '
        { pt = tolower($3) }
        pt == guid || pt == "0xef" { print $1; exit }
    '
}

# True si le disque semble contenir Windows (NTFS, BitLocker, MSR, WinRE)
kuilinga_has_windows() {
    awk -v msr="${KUILINGA_GUID_MSR}" -v re="${KUILINGA_GUID_WINRE}" '
        { fs = tolower($2); pt = tolower($3)
          if (fs == "ntfs" || fs == "bitlocker" || pt == msr || pt == re) found = 1 }
        END { exit(found ? 0 : 1) }
    '
}

# True si au moins une partition porte un système de fichiers (données existantes)
kuilinga_has_data() {
    awk '
        { fs = tolower($2); if (fs != "" && fs != "none") found = 1 }
        END { exit(found ? 0 : 1) }
    '
}

# True si BitLocker est présent
kuilinga_has_bitlocker() {
    awk '{ if (tolower($2) == "bitlocker") found = 1 }
         END { exit(found ? 0 : 1) }'
}

# Système de fichiers d'une partition précise dans la description (« none » si inconnue)
kuilinga_fstype_of() {
    local part="$1"
    awk -v p="${part}" '$1 == p { print $2; found = 1; exit } END { if (!found) print "none" }'
}

# Plus grande zone non partitionnée, depuis la sortie de `sfdisk -F <disque>` (stdin).
# Affiche "debut fin secteurs" (en secteurs logiques) ou rien.
kuilinga_largest_free_region() {
    awk '
        $1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ {
            if ($3 + 0 > best) { best = $3 + 0; s = $1; e = $2 }
        }
        END { if (best > 0) print s, e, best }
    '
}

# Secteurs → MiB (arrondi inférieur). $1 = nb secteurs, $2 = taille secteur (octets)
kuilinga_sectors_to_mib() {
    local sectors="$1" ss="${2:-512}"
    echo $(( sectors * ss / 1024 / 1024 ))
}

# Aligne un secteur de début sur 1 MiB (vers le haut). $1 = secteur, $2 = taille secteur
kuilinga_align_mib_up() {
    local sector="$1" ss="${2:-512}"
    local per_mib=$(( 1024 * 1024 / ss ))
    echo $(( (sector + per_mib - 1) / per_mib * per_mib ))
}

# Taille minimale de racine (MiB) à partir de la taille DÉCOMPRESSÉE du système.
# $1 = taille décompressée (MiB). Marge 25 % + 2 GiB (logs, cache pacman, mises à jour).
kuilinga_min_root_mib() {
    local sys_mib="$1"
    echo $(( sys_mib + sys_mib / 4 + 2048 ))
}

# Taille approximative décompressée du squashfs, en MiB.
# `unsquashfs -llc` liste les fichiers sans les extraire ; on additionne leurs
# tailles réelles au lieu de multiplier arbitrairement la taille compressée.
# Le résultat reste volontairement majoré ensuite par kuilinga_min_root_mib().
kuilinga_squashfs_uncompressed_mib() {
    local sfs="$1" bytes
    [[ -f "${sfs}" ]] || return 1
    bytes="$(timeout 180 unsquashfs -llc "${sfs}" 2>/dev/null \
        | awk '$1 ~ /^-/ && $3 ~ /^[0-9]+$/ {sum += $3} END {print sum + 0}' || true)"
    [[ "${bytes}" =~ ^[0-9]+$ ]] && (( bytes > 0 )) || return 1
    echo $(( (bytes + 1048575) / 1048576 ))
}

# Table GPT du mode « effacement total », au format sfdisk (stdout).
# $1 = UEFI|BIOS, $2 = swap en MiB (0 = pas de swap), $3 = /boot séparé en MiB (0 = aucun).
# Ordre : EFI 512M (ou BIOS boot 1M), swap, /boot, racine (reste du disque).
kuilinga_auto_sfdisk_script() {
    local firmware="$1" swap_mib="${2:-0}" boot_mib="${3:-0}"
    echo "label: gpt"
    if [[ "${firmware}" == "UEFI" ]]; then
        echo ",512M,U"
    else
        echo ",1M,21686148-6449-6E6F-744E-656564454649"
    fi
    (( swap_mib > 0 )) && echo ",${swap_mib}M,S"
    (( boot_mib > 0 )) && echo ",${boot_mib}M,L"
    echo ",,L"
}

# Numéros de partition correspondant à kuilinga_auto_sfdisk_script (mêmes arguments).
# Affiche "esp swap boot racine" ; 0 = partition absente.
kuilinga_auto_part_numbers() {
    local firmware="$1" swap_mib="${2:-0}" boot_mib="${3:-0}"
    local n=1 esp=0 swap=0 boot=0
    [[ "${firmware}" == "UEFI" ]] && esp=1
    (( swap_mib > 0 )) && { n=$(( n + 1 )); swap=${n}; }
    (( boot_mib > 0 )) && { n=$(( n + 1 )); boot=${n}; }
    echo "${esp} ${swap} ${boot} $(( n + 1 ))"
}

# Partitions ajoutées en dual boot (entrée de `sfdisk --append`, stdout).
# $1 = premier secteur (aligné), $2 = dernier secteur, $3 = taille secteur (octets),
# $4 = /boot séparé en MiB (0 = aucun ; LUKS). Avec /boot : « KuilingaOS-boot »
# puis « KuilingaOS » (racine) ; l'installateur les reconnaît par ce nom GPT.
kuilinga_dualboot_sfdisk_script() {
    local start="$1" end="$2" ss="${3:-512}" boot_mib="${4:-0}"
    local linux="0FC63DAF-8483-4772-8E79-3D69C8477DE4" boot_sectors
    if (( boot_mib > 0 )); then
        boot_sectors=$(( boot_mib * 1024 * 1024 / ss ))
        printf 'start=%s, size=%s, type=%s, name="KuilingaOS-boot"\n' "${start}" "${boot_sectors}" "${linux}"
        start=$(( start + boot_sectors ))
    fi
    printf 'start=%s, size=%s, type=%s, name="KuilingaOS"\n' "${start}" "$(( end - start + 1 ))" "${linux}"
}

# Taille minimale de la PARTITION racine (MiB) : kuilinga_min_root_mib est l'espace
# LIBRE requis après formatage ; ext4 et LUKS en consomment une partie (tables
# d'inodes, journal, réserve, en-tête LUKS) → +5 %. $1 = MIN_ROOT_MIB.
kuilinga_min_root_part_mib() {
    local min_root="$1"
    echo $(( min_root + min_root / 20 ))
}

# Taille de racine CONSEILLÉE (MiB) : minimum + 10 Gio pour les documents, le cache
# pacman et les mises à jour. En dessous, l'installation reste possible mais le
# disque se remplit vite. $1 = MIN_ROOT_MIB.
kuilinga_recommended_root_mib() {
    local min_root="$1"
    echo $(( min_root + 10240 ))
}

# Taille de la racine (MiB) que laissera le mode « effacement total » sur un disque.
# $1 = taille du disque (MiB), $2 = UEFI|BIOS, $3 = swap (MiB), $4 = /boot (MiB).
# 2 MiB réservés à l'alignement et à la GPT de secours.
kuilinga_auto_root_mib() {
    local disk_mib="$1" firmware="$2" swap_mib="${3:-0}" boot_mib="${4:-0}" first=1
    [[ "${firmware}" == "UEFI" ]] && first=512
    echo $(( disk_mib - 2 - first - swap_mib - boot_mib ))
}
