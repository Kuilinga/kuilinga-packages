#!/usr/bin/env bash
# Tests de apply-branding.sh (hook pacman 90-kuilinga-branding dans kuilinga-kde-theme)
# sur une fausse racine qui simule les paquets installés — sans root, sans ISO.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KDE_FILES="${ROOT_DIR}/packages/kuilinga-kde-theme/files"
SCRIPT="${KDE_FILES}/usr/lib/kuilinga/apply-branding.sh"
HOOK="${KDE_FILES}/usr/share/libalpm/hooks/90-kuilinga-branding.hook"
R="$(mktemp -d)"
trap 'rm -rf "${R}"' EXIT

fail=0
ok()  { printf '  [OK] %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; fail=$((fail + 1)); }
same() { cmp -s "$1" "$2"; }

echo "=== Tests personnalisations bureau (apply-branding.sh FHS) ==="

OO="${R}/opt/onlyoffice/desktopeditors"
mkdir -p "${OO}" \
         "${R}/usr/share/icons/hicolor/scalable/apps" \
         "${R}/usr/share/icons/hicolor/64x64/apps" \
         "${R}/usr/share/pixmaps" \
         "${R}/usr/share/applications" \
         "${R}/etc/xdg"

cat > "${R}/etc/xdg/kdeglobals" <<'EOF'
[General]
font=Inter,10,-1,5,400,0,0,0,0,0
fixed=Fira Code,10,-1,5,400,0,0,0,0,0
smallFont=Inter,8,-1,5,400,0,0,0,0,0
toolBarFont=Inter,10,-1,5,400,0,0,0,0,0
menuFont=Inter,10,-1,5,400,0,0,0,0,0
EOF

echo "<svg>kuilinga-office</svg>" > "${R}/usr/share/icons/hicolor/scalable/apps/kuilinga-office.svg"
echo "png logo kuilinga" > "${R}/usr/share/pixmaps/kuilinga-logo.png"
echo "png oo" > "${R}/usr/share/icons/hicolor/64x64/apps/onlyoffice-desktopeditors.png"
mkdir -p "${R}/usr/share/icons/Papirus-Dark/48x48/apps"
echo "svg wine" > "${R}/usr/share/icons/Papirus-Dark/48x48/apps/wine.svg"
printf '[Desktop Entry]\nName=Wine\nExec=wine\n' > "${R}/usr/share/applications/wine.desktop"
printf '[Desktop Entry]\nName=Firefox\nName[fr]=Firefox\nExec=firefox %%u\n\n[Desktop Action new-window]\nName=Nouvelle fenêtre\nExec=firefox --new-window\n' \
    > "${R}/usr/share/applications/firefox.desktop"
printf '[Desktop Entry]\nName=Dolphin\nExec=dolphin\n' > "${R}/usr/share/applications/org.kde.dolphin.desktop"
printf '[Desktop Entry]\nName=System Monitor\nExec=plasma-systemmonitor\n' > "${R}/usr/share/applications/org.kde.plasma-systemmonitor.desktop"

run() { KUILINGA_ROOT="${R}" bash "${SCRIPT}" >/dev/null; }
run

echo "[icônes WM_CLASS et logo]"
if [[ ! -e "${R}/usr/share/icons/hicolor/64x64/apps/onlyoffice-desktopeditors.png" \
   || "$(cat "${R}/usr/share/icons/hicolor/64x64/apps/onlyoffice-desktopeditors.png")" != "png oo" ]]; then
    ok "icône OnlyOffice d'origine remplacée ou purgée"
else
    bad "icône d'origine non remplacée"
fi
if same "${R}/usr/share/icons/hicolor/scalable/apps/kuilinga-office.svg" "${R}/usr/share/icons/hicolor/scalable/apps/DesktopEditors.svg"; then
    ok "icône WM_CLASS DesktopEditors = Kuilinga Office"
else
    bad "icône WM_CLASS manquante"
fi
if same "${R}/usr/share/pixmaps/kuilinga-logo.png" "${R}/usr/share/icons/hicolor/256x256/apps/kuilinga-logo.png"; then
    ok "icône 256x256 kuilinga-logo enregistrée"
else
    bad "icône 256x256 kuilinga-logo manquante"
fi
if same "${R}/usr/share/pixmaps/kuilinga-logo.png" "${R}/usr/share/icons/hicolor/256x256/apps/wine.png" \
   && [[ ! -e "${R}/usr/share/icons/Papirus-Dark/48x48/apps/wine.svg" ]]; then
    ok "icônes Wine remplacées par le logo Kuilinga (KuilingaEXE)"
else
    bad "icônes Wine non remplacées"
fi
if grep -qx 'NoDisplay=true' "${R}/usr/local/share/applications/wine.desktop"; then
    ok "entrée menu Wine masquée (NoDisplay=true)"
else
    bad "entrée menu Wine non masquée"
fi

echo "[noms d'applications et raccourcis]"
F="${R}/usr/local/share/applications/firefox.desktop"
if grep -qx "Name=Firefox" "${F}" && grep -qx "Name\[fr\]=Firefox" "${F}"; then
    ok "Firefox libellé court (sans troncature bureau)"
else
    bad "Firefox non normalisé"
fi
if grep -qx "Name=Nouvelle fenêtre" "${F}"; then
    ok "action « Nouvelle fenêtre » intacte"
else
    bad "action renommée à tort"
fi
if grep -qx "Name=Fichiers" "${R}/usr/local/share/applications/org.kde.dolphin.desktop"; then
    ok "Dolphin → Fichiers"
else
    bad "Dolphin non renommé"
fi
if grep -qx "Name=Gestionnaire de Tâches" "${R}/usr/local/share/applications/org.kde.plasma-systemmonitor.desktop"; then
    ok "System Monitor → Gestionnaire de Tâches"
else
    bad "System Monitor non renommé"
fi
if [[ ! -e "${R}/etc/skel/Desktop/firefox.desktop" && ! -e "${R}/etc/skel/Desktop/fichiers.desktop" ]]; then
    ok "bureau épuré : pas de raccourcis Firefox/Fichiers en double sur skel/Desktop"
else
    bad "raccourcis Firefox/Fichiers encore copiés sur le bureau"
fi

echo "[normalisation polices Qt6 kdeglobals]"
if grep -qx 'font=Inter,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1' "${R}/etc/xdg/kdeglobals" \
   && grep -qx 'fixed=Fira Code,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1' "${R}/etc/xdg/kdeglobals" \
   && grep -qx 'smallFont=Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1' "${R}/etc/xdg/kdeglobals"; then
    ok "polices Qt6 normalisées (16 champs, 9 pt Regular)"
else
    bad "polices Qt6 non normalisées dans kdeglobals"
fi

echo "[idempotence]"
snap() { (cd "${R}" && find . -type f -exec md5sum {} + | sort); }
before="$(snap)"; run; after="$(snap)"
if [[ "${before}" == "${after}" ]]; then
    ok "deuxième exécution : aucun changement"
else
    bad "script non idempotent"
fi

echo "[hook pacman]"
if grep -q '^Exec = /usr/lib/kuilinga/apply-branding.sh$' "${HOOK}"; then
    ok "hook → /usr/lib/kuilinga/apply-branding.sh"
else
    bad "Exec du hook"
fi
if grep -q '^When = PostTransaction$' "${HOOK}"; then
    ok "PostTransaction"
else
    bad "When"
fi
for t in kuilinga-office kuilinga-office-branding kuilinga-kde-theme kuilinga-runerexe wine papirus-icon-theme firefox dolphin plasma-systemmonitor; do
    if ! grep -qx "Target = ${t}" "${HOOK}"; then
        bad "cible manquante : ${t}"
    fi
done
ok "cibles : paquets personnalisés vérifiés"
if ! grep -q 'remove from airootfs' "${HOOK}"; then
    ok "hook conservé sur le système installé"
else
    bad "hook supprimé par zzzz99"
fi

echo
if (( fail > 0 )); then echo "=== ${fail} échec(s) ==="; exit 1; fi
echo "=== Personnalisations bureau OK ==="
