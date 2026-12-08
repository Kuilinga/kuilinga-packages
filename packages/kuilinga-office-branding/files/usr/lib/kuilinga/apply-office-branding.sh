#!/usr/bin/env bash
# Applique le branding Kuilinga Office sur OnlyOffice sans jamais toucher aux fichiers .js
# ni aux logos des fournisseurs cloud tiers (Nextcloud, Dropbox, Moodle, etc.).
set -uo pipefail

R="${KUILINGA_ROOT:-}"
OO="${R}/opt/onlyoffice"
BRAND="${R}/usr/share/kuilinga/branding/onlyoffice"

[[ -d "${OO}" ]] || exit 0

if [[ -d "${BRAND}" ]]; then
    for logo in buttonlogo.svg buttonlogo_dark.svg; do
        src="${BRAND}/${logo}"
        dst="${OO}/desktopeditors/providers/onlyoffice/assets/${logo}"
        [[ -f "${src}" && -f "${dst}" ]] && cp -f "${src}" "${dst}" 2>/dev/null || true
    done
    for logo in header-logo_s.svg dark-logo_s.svg logo_s.svg logo-white_s.svg; do
        src="${BRAND}/${logo}"
        [[ -f "${src}" ]] || continue
        find "${OO}/desktopeditors/editors" -name "${logo}" -type f \
            -exec cp -f "${src}" {} \; 2>/dev/null || true
    done
fi

find "${OO}" -type f \( -path '*/locale/*.json' -o -path '*/translations/*.json' \) \
    -exec grep -lE '\b(ONLYOFFICE|OnlyOffice)\b' {} + 2>/dev/null \
    | while IFS= read -r f; do
        sed -i -E \
            -e 's/\bONLYOFFICE\b/KUILINGA OFFICE/g' \
            -e 's/\bOnlyOffice\b/Kuilinga Office/g' "${f}"
      done

find "${OO}" -type f -name 'index.html' \
    -exec grep -lE '<title>[^<]*(ONLYOFFICE|OnlyOffice)' {} + 2>/dev/null \
    | while IFS= read -r f; do
        sed -i -E \
            -e 's|(<title>[^<]*)\bONLYOFFICE\b|\1KUILINGA OFFICE|g' \
            -e 's|(<title>[^<]*)\bOnlyOffice\b|\1Kuilinga Office|g' "${f}"
      done

rm -f "${R}/usr/share/applications/onlyoffice-desktopeditors.desktop"
exit 0
