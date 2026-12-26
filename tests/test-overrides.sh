#!/usr/bin/env bash
# Tests des personnalisations appliquées par hook pacman (kuilinga-kde-theme + kuilinga-base).
# Sans root : exécuté sur une fausse racine dans un dossier temporaire.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KDE_FILES="${ROOT_DIR}/packages/kuilinga-kde-theme/files"
BASE_FILES="${ROOT_DIR}/packages/kuilinga-base/files"
APPLY="${KDE_FILES}/usr/lib/kuilinga/apply-overrides"
HOOK="${KDE_FILES}/usr/share/libalpm/hooks/80-kuilinga-overrides.hook"
SRC="${KDE_FILES}/usr/share/kuilinga/overrides"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
fail=0

ok()  { printf '  [OK] %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; fail=$((fail + 1)); }

echo "=== Tests personnalisations (overrides FHS) ==="

bash -n "${APPLY}" && ok "syntaxe apply-overrides" || bad "syntaxe apply-overrides"

# 1. Le hook cible exactement les fichiers présents dans overrides/
expected="$(cd "${SRC}" && find . -type f | sed 's|^\./||' | sort)"
declared="$(sed -n 's/^Target = //p' "${HOOK}" | sort)"
if [[ "${expected}" == "${declared}" ]]; then ok "Targets du hook = contenu de overrides/"
else bad "Targets du hook ≠ overrides/ (régénérer la liste Target du hook)"; diff <(echo "${expected}") <(echo "${declared}") || true; fi

# 2. Hook FHS conservé sur le système final
if grep -q 'remove from airootfs' "${HOOK}"; then bad "le hook contient « remove from airootfs »"
else ok "hook conservé sur le système final"; fi
grep -q '^When = PostTransaction$' "${HOOK}" && ok "hook PostTransaction" || bad "hook sans When = PostTransaction"
grep -q '^Exec = /usr/lib/kuilinga/apply-overrides$' "${HOOK}" && ok "Exec FHS /usr/lib/kuilinga/apply-overrides" || bad "Exec du hook non FHS"

# 3. Fausse racine « paquets installés » : chaque fichier est remplacé par la version Kuilinga
fake="${TMP}/racine"
while IFS= read -r rel; do
    mkdir -p "${fake}/$(dirname "${rel}")"
    echo "fichier du paquet" > "${fake}/${rel}"
done <<<"${expected}"
KUILINGA_OVERRIDES_DIR="${SRC}" KUILINGA_OVERRIDES_DEST="${fake}" "${APPLY}"
ko=0
while IFS= read -r rel; do
    cmp -s "${SRC}/${rel}" "${fake}/${rel}" || { bad "non remplacé : ${rel}"; ko=1; }
done <<<"${expected}"
(( ko == 0 )) && ok "tous les fichiers des paquets sont remplacés"

# 4. Paquet absent (dossier inexistant) : rien n'est créé
empty="${TMP}/vide"; mkdir -p "${empty}"
KUILINGA_OVERRIDES_DIR="${SRC}" KUILINGA_OVERRIDES_DEST="${empty}" "${APPLY}"
if [[ -z "$(find "${empty}" -mindepth 1 -print -quit)" ]]; then ok "paquet absent : aucun dossier recréé"
else bad "le script a créé des fichiers pour des paquets absents"; fi

# 5. Idempotent
KUILINGA_OVERRIDES_DIR="${SRC}" KUILINGA_OVERRIDES_DEST="${fake}" "${APPLY}" && ok "deuxième exécution sans erreur"

# 6. Hook « update-done » dans kuilinga-base : trié APRÈS 30-systemd-update.hook
UPD="${BASE_FILES}/usr/share/libalpm/hooks/95-kuilinga-update-done.hook"
bash -n "${BASE_FILES}/usr/lib/kuilinga/update-done" && ok "syntaxe update-done" || bad "syntaxe update-done"
[[ "$(basename "${UPD}")" > "30-systemd-update.hook" ]] && ok "update-done trié après 30-systemd-update.hook" \
  || bad "update-done s'exécuterait avant 30-systemd-update.hook"
grep -q '^Exec = /usr/lib/kuilinga/update-done$' "${UPD}" && ok "Exec FHS /usr/lib/kuilinga/update-done" || bad "Exec update-done non FHS"
grep -q 'remove from airootfs' "${UPD}" && bad "update-done serait supprimé" || ok "update-done conservé sur le système final"

echo
if (( fail > 0 )); then echo "=== ${fail} échec(s) ==="; exit 1; fi
echo "=== Personnalisations OK ==="
