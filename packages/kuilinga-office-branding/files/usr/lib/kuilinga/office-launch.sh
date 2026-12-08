#!/usr/bin/env bash
# Lanceur commun Kuilinga Office (Word, Excel, PowerPoint, PDF) → OnlyOffice.
# shellcheck shell=bash
#
# Les .desktop passent %U : des URL (file:///home/u/Mon%20rapport.docx), une ou
# plusieurs. On les convertit en chemins absolus et on les transmet TOUTES.

# URL file:// → chemin local décodé ; chemin relatif → absolu ; autre URL inchangée
kuilinga_office_path() {
    local a="$1"
    case "${a}" in
        file://*)
            a="${a#file://}"
            a="${a#localhost}"
            a="$(printf '%b' "${a//%/\\x}")"
            ;;
    esac
    if [[ "${a}" == *://* ]]; then
        printf '%s\n' "${a}"
    else
        realpath -m -- "${a}"
    fi
}

# $1 = option « nouveau document » (ex. --new:word, vide pour PDF), puis les fichiers
kuilinga_office_open() {
    local new_flag="$1"; shift
    local args=() a
    for a in "$@"; do
        [[ -n "${a}" ]] && args+=("$(kuilinga_office_path "${a}")")
    done
    # OnlyOffice embarque son propre Qt5 sans plugin Wayland (libqxcb.so uniquement).
    # Sous KDE Plasma 6 Wayland, forcer xcb (XWayland) évite un échec silencieux au lancement.
    export QT_QPA_PLATFORM=xcb
    # En machine virtuelle (QEMU/virgl, VirtualBox…), l'intégration OpenGL/EGL Qt5+CEF
    # sous XWayland peut planter à la fermeture d'onglets (notamment Excel).
    if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt -q; then
        export LIBGL_ALWAYS_SOFTWARE=1
        export QT_XCB_GL_INTEGRATION=none
    fi
    if [[ ${#args[@]} -eq 0 ]]; then
        if [[ -n "${new_flag}" ]]; then
            exec onlyoffice-desktopeditors "${new_flag}"
        fi
        exec onlyoffice-desktopeditors
    fi
    exec onlyoffice-desktopeditors "${args[@]}"
}
