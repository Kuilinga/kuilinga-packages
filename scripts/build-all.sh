#!/usr/bin/env bash
# Compile tous les paquets KuilingaOS v2 et génère le dépôt pacman local repo/x86_64/
#
# Variables optionnelles :
#   REPO_DIR=...      dossier de sortie du dépôt (défaut : repo/x86_64)
#   GPG_KEY_ID=...    empreinte GPG pour signer les paquets et la base .db
#   BUILD_OFFICE=0    exclut la suite native Rust (incluse par défaut)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$(realpath -m -- "${ROOT_DIR}")"
REPO_DIR="$(realpath -m -- "${REPO_DIR:-${ROOT_DIR}/repo/x86_64}")"
BUILD_OFFICE="${BUILD_OFFICE:-1}"

if [[ "${REPO_DIR}" != "${ROOT_DIR}/"* && "${REPO_DIR}" != /tmp/* ]]; then
  echo "Erreur: REPO_DIR doit être sous ${ROOT_DIR}/ ou sous /tmp/." >&2
  exit 1
fi
PACKAGES=(
  # Socle & sécurité
  kuilinga-keyring
  kuilinga-base
  kuilinga-apparmor-profiles
  # Bureau, thème & bureautique
  kuilinga-fonts
  kuilinga-kde-theme
  kuilinga-wallpapers
  kuilinga-office
  kuilinga-office-branding
  kuilinga-control-center
  kuilinga-runerexe
  # Installation & session live
  kuilinga-installer
  kuilinga-live
  # Méta-paquets métiers (standard Arch Linux)
  kuilinga-meta-office
  kuilinga-meta-admin
  kuilinga-meta-dev
  kuilinga-meta-multimedia
)
if [[ "${BUILD_OFFICE}" == "1" ]]; then
  PACKAGES+=(kuilinga-kwrite kuilinga-kequa kuilinga-kprez)
fi

mkdir -p -- "${REPO_DIR}"
rm -f "${REPO_DIR}"/*.pkg.tar.zst "${REPO_DIR}"/*.pkg.tar.zst.sig \
      "${REPO_DIR}"/kuilinga.db* "${REPO_DIR}"/kuilinga.files*

SIGN_ARGS=()
if [[ -n "${GPG_KEY_ID:-}" ]]; then
  SIGN_ARGS=(--sign --key "${GPG_KEY_ID}")
  echo "Signature GPG activée : ${GPG_KEY_ID}"
fi

for pkg in "${PACKAGES[@]}"; do
  pkg_dir="${ROOT_DIR}/packages/${pkg}"
  echo "=== Build ${pkg} ==="
  (
    cd "${pkg_dir}"
    PKGDEST="${REPO_DIR}" makepkg -f --nodeps --clean "${SIGN_ARGS[@]}"
  )
done

echo "=== Génération de la base pacman (kuilinga.db.tar.zst) ==="
REPO_ADD_ARGS=()
if [[ -n "${GPG_KEY_ID:-}" ]]; then
  REPO_ADD_ARGS=(--sign --key "${GPG_KEY_ID}")
fi
repo-add "${REPO_ADD_ARGS[@]}" "${REPO_DIR}/kuilinga.db.tar.zst" "${REPO_DIR}"/*.pkg.tar.zst

# Exporter la clé publique ASCII et l'index à la racine du dépôt
REPO_ROOT="$(dirname "${REPO_DIR}")"
mkdir -p "${REPO_ROOT}"
cp -f "${ROOT_DIR}/packages/kuilinga-keyring/files/usr/share/pacman/keyrings/kuilinga.asc" "${REPO_ROOT}/kuilinga.gpg"

# Index minimal pour GitHub Pages
cat > "${REPO_ROOT}/index.html" <<'EOF'
<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <title>Dépôt Pacman KuilingaOS</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #0b0f14; color: #f3f4f6; max-width: 760px; margin: 4rem auto; padding: 0 1.5rem; }
    h1 { color: #10b981; }
    h2 { color: #e5e7eb; margin-top: 2rem; font-size: 1.1rem; }
    pre { background: #111827; border: 1px solid #1f2937; padding: 1rem; border-radius: 8px; overflow-x: auto; }
    code { color: #34d399; }
    li { margin: 0.35rem 0; color: #d1d5db; }
  </style>
</head>
<body>
  <h1>KuilingaOS Pacman Repository</h1>
  <p>Dépôt officiel signé GPG des paquets KuilingaOS (<code>x86_64</code> / <code>any</code>).</p>
  <p>Empreinte GPG : <code>4DA78C3C7607185D48796B0B21462AC637E99DC9</code> (<a href="kuilinga.gpg" style="color:#34d399">kuilinga.gpg</a>)</p>
  <pre>[kuilinga]
SigLevel = Required DatabaseRequired
Server = https://kuilinga.github.io/kuilinga-packages/$arch</pre>
  <h2>Paquets disponibles</h2>
  <ul>
    <li><strong>Socle &amp; sécurité</strong> : <code>kuilinga-keyring</code>, <code>kuilinga-base</code>, <code>kuilinga-apparmor-profiles</code></li>
    <li><strong>Bureau &amp; applications</strong> : <code>kuilinga-fonts</code>, <code>kuilinga-kde-theme</code>, <code>kuilinga-wallpapers</code>, <code>kuilinga-kwrite</code>, <code>kuilinga-kequa</code>, <code>kuilinga-kprez</code>, <code>kuilinga-office</code>, <code>kuilinga-office-branding</code>, <code>kuilinga-control-center</code>, <code>kuilinga-runerexe</code></li>
    <li><strong>Installation &amp; live</strong> : <code>kuilinga-installer</code>, <code>kuilinga-live</code></li>
    <li><strong>Méta-paquets métiers</strong> : <code>kuilinga-meta-office</code>, <code>kuilinga-meta-admin</code>, <code>kuilinga-meta-dev</code>, <code>kuilinga-meta-multimedia</code></li>
  </ul>
</body>
</html>
EOF

echo
echo "=== Dépôt prêt dans ${REPO_DIR} ==="
ls -lh "${REPO_DIR}"
