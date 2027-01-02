#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# apply-branding.sh — personnalisations bureau KuilingaOS (icônes WM_CLASS
# Kuilinga Office, noms français des applications, raccourcis bureau).
#
# Lancé par le hook pacman /etc/pacman.d/hooks/90-kuilinga-branding.hook :
#   • pendant la construction de l'ISO ;
#   • sur le système installé, après chaque mise à jour des paquets cibles.
#
# Note architecture v2 :
#   • Les fichiers dans /usr/share/kuilinga/overrides/ sont appliqués par
#     80-kuilinga-overrides.hook (kuilinga-apply-overrides).
#   • Les logos/traductions d'OnlyOffice sont gérés par le paquet
#     kuilinga-office-branding (90-kuilinga-office-branding.hook).
#   • Ce script ne touche jamais aux fichiers .js d'OnlyOffice.
#
# Idempotent : peut être relancé autant de fois que nécessaire.
# KUILINGA_ROOT : préfixe de racine (tests uniquement ; vide en production).
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail

R="${KUILINGA_ROOT:-}"
say() { echo "[kuilinga-branding] $*"; }

# ── 1. Icône Kuilinga Office dans la barre des tâches (WM_CLASS) ─────────────
# KDE associe l'icône d'une fenêtre à son WM_CLASS (« DesktopEditors »…) :
# l'icône Kuilinga est enregistrée sous tous ces noms.
OO="${R}/opt/onlyoffice"
ICONS="${R}/usr/share/icons/hicolor"
KICON="${ICONS}/scalable/apps/kuilinga-office.svg"
if [[ -f "${KICON}" && -d "${OO}" ]]; then
    find "${R}/usr/share/icons/" -iname '*onlyoffice*' ! -path '*/kuilinga*' -type f -delete 2>/dev/null || true
    mkdir -p "${ICONS}/scalable/apps"
    for name in ONLYOFFICE onlyoffice onlyoffice-desktopeditors DesktopEditors desktopeditors; do
        cp -f "${KICON}" "${ICONS}/scalable/apps/${name}.svg"
    done
    if command -v rsvg-convert >/dev/null 2>&1; then
        for size in 256 128 64 48 32; do
            mkdir -p "${ICONS}/${size}x${size}/apps"
            for name in ONLYOFFICE onlyoffice onlyoffice-desktopeditors DesktopEditors desktopeditors \
                        kuilinga-office kuilinga-word kuilinga-excel kuilinga-powerpoint kuilinga-pdf; do
                src="${ICONS}/scalable/apps/${name}.svg"
                [[ "${name}" == kuilinga-* ]] || src="${KICON}"
                [[ -f "${src}" ]] || continue
                rsvg-convert -w "${size}" -h "${size}" "${src}" \
                    -o "${ICONS}/${size}x${size}/apps/${name}.png" 2>/dev/null || true
            done
        done
    fi
    say "icônes Kuilinga Office enregistrées"
fi
if [[ -f "${R}/usr/share/pixmaps/kuilinga-logo.png" ]]; then
    mkdir -p "${ICONS}/256x256/apps" "${ICONS}/256x256/mimetypes"
    cp -f "${R}/usr/share/pixmaps/kuilinga-logo.png" "${ICONS}/256x256/apps/kuilinga-logo.png"

    # Remplace toutes les icônes Wine par le logo Kuilinga (dock, menu, gestionnaire de fichiers)
    for theme_dir in "${ICONS}" "${R}/usr/share/icons/Papirus" "${R}/usr/share/icons/Papirus-Dark" "${R}/usr/share/icons/breeze" "${R}/usr/share/icons/breeze-dark"; do
        [[ -d "${theme_dir}" ]] || continue
        find "${theme_dir}" \( -iname 'wine*.svg' -o -iname 'wine*.png' -o -iname 'application-x-ms-dos-executable.*' -o -iname 'application-x-msdownload.*' -o -iname 'application-x-winexe.*' \) \
            ! -path '*/kuilinga*' \( -type f -o -type l \) -delete 2>/dev/null || true
    done
    for name in wine wine-notepad wine-winecfg wine-uninstaller wine-winefile wine-winemine wine-wordpad notepad; do
        cp -f "${R}/usr/share/pixmaps/kuilinga-logo.png" "${ICONS}/256x256/apps/${name}.png"
    done
    for mime_icon in application-x-ms-dos-executable application-x-msdownload application-x-winexe; do
        cp -f "${R}/usr/share/pixmaps/kuilinga-logo.png" "${ICONS}/256x256/mimetypes/${mime_icon}.png"
    done
    say "icônes Wine remplacées par le logo Kuilinga (KuilingaEXE)"
fi
if [[ -z "${R}" ]] && command -v gtk-update-icon-cache >/dev/null 2>&1; then
    for theme_dir in /usr/share/icons/hicolor /usr/share/icons/Papirus /usr/share/icons/Papirus-Dark /usr/share/icons/breeze /usr/share/icons/breeze-dark; do
        [[ -d "${theme_dir}" ]] && gtk-update-icon-cache -f -t "${theme_dir}" >/dev/null 2>&1 || true
    done
fi

# ── 2. Noms français des applications (surcharges XDG, hors paquets) ─────────
# /usr/local/share/applications est prioritaire dans XDG_DATA_DIRS. Seul le nom
# de l'entrée principale change (pas les Actions du .desktop).
APPS="${R}/usr/local/share/applications"
mkdir -p "${APPS}"
rename_app() {
    local id="$1" name="$2" src="${R}/usr/share/applications/$1.desktop"
    [[ -f "${src}" ]] || return 0
    awk -v n="${name}" '
        /^\[Desktop Entry\]/   { main = 1; print; next }
        /^\[/                  { main = 0 }
        main && /^Name=/       { print "Name=" n; next }
        main && /^Name\[fr\]=/ { print "Name[fr]=" n; next }
        { print }
    ' "${src}" > "${APPS}/${id}.desktop"
    say "nom : ${id} → ${name}"
}
rename_app org.kde.dolphin "Fichiers"
rename_app firefox "Firefox"
rename_app org.kde.plasma-systemmonitor "Gestionnaire de Tâches"

# Masque toute entrée .desktop Wine amont dans les menus (remplacée par KuilingaEXE)
if [[ -d "${R}/usr/share/applications" ]]; then
    while IFS= read -r -d '' wf; do
        base="$(basename "${wf}")"
        printf '[Desktop Entry]\nType=Application\nName=%s\nNoDisplay=true\nHidden=true\n' "${base%.desktop}" \
            > "${APPS}/${base}"
        say "masqué : ${base} (remplacé par KuilingaEXE)"
    done < <(find "${R}/usr/share/applications" -maxdepth 1 -type f -iname '*wine*.desktop' -print0)
fi
if [[ -z "${R}" ]]; then
    update-desktop-database -q /usr/local/share/applications 2>/dev/null || true
fi

# ── 2b. Correction police Qt6 dans /etc/xdg/kdeglobals ───────────────────────
# Dans Qt6, une chaîne QFont à 10 champs (ex. Inter,10,-1,5,400,0,0,0,0,0) est
# lue comme un ancien format Qt5 (poids 0–99) : 400 est plafonné à 99 (Black/Gras).
# On normalise vers le format Qt6 (16 champs, taille 9 pt, poids Regular 400).
KDEGLOBALS="${R}/etc/xdg/kdeglobals"
if [[ -f "${KDEGLOBALS}" ]] && grep -qE '^(font|fixed|smallFont|toolBarFont|menuFont)=[^,]+,[0-9]+,-1,5,400,0,0,0,0,0$' "${KDEGLOBALS}"; then
    sed -i -E \
        -e 's/^(font|toolBarFont|menuFont)=Inter,10,-1,5,400,0,0,0,0,0$/\1=Inter,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1/' \
        -e 's/^fixed=Fira Code,10,-1,5,400,0,0,0,0,0$/fixed=Fira Code,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1/' \
        -e 's/^smallFont=Inter,8,-1,5,400,0,0,0,0,0$/smallFont=Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1/' \
        "${KDEGLOBALS}"
    say "polices Qt6 normalisées dans /etc/xdg/kdeglobals (9 pt Regular)"
fi

# Note : les raccourcis Firefox et Fichiers sont épinglés dans le dock flottant
# (barre des tâches) afin de garder le bureau épuré.
exit 0
