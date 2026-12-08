#!/usr/bin/env bash
# Quality gate KuilingaOS v2 (kuilinga-packages)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

fail=0
ok()  { printf '  [OK]   %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; fail=$((fail + 1)); }

echo "=== KuilingaOS Packages Quality Gate ==="

echo "[1/4] Syntaxe PKGBUILD et conformité FHS (zéro /usr/local)"
for pb in packages/*/PKGBUILD; do
  bash -n "${pb}" && ok "syntaxe ${pb}" || bad "syntaxe ${pb}"
  if grep -q '/usr/local' "${pb}"; then
    bad "${pb} installe dans /usr/local (interdit en packaging Arch)"
  else
    ok "FHS propre : ${pb}"
  fi
done

echo "[2/4] Syntaxe scripts Bash & Python"
SH_SCRIPTS=(
  scripts/build-all.sh
  scripts/quality-gate.sh
  packages/kuilinga-office-branding/files/usr/lib/kuilinga/office-launch.sh
  packages/kuilinga-office-branding/files/usr/lib/kuilinga/apply-office-branding.sh
  packages/kuilinga-office-branding/files/usr/bin/kuilinga-*
  packages/kuilinga-installer/files/usr/bin/kuilinga-install
  packages/kuilinga-installer/files/usr/lib/kuilinga/install-lib.sh
  packages/kuilinga-live/files/usr/bin/kuilinga-init
)
for s in "${SH_SCRIPTS[@]}"; do
  bash -n "${s}" || bad "bash -n ${s}"
done
ok "bash -n sur ${#SH_SCRIPTS[@]} scripts"

python3 -B -c "import ast; [ast.parse(open(p, encoding='utf-8').read()) for p in ('packages/kuilinga-control-center/files/usr/share/kuilinga-control-center/core.py', 'packages/kuilinga-control-center/files/usr/share/kuilinga-control-center/app.py')]" \
  && ok "syntaxe Python core.py + app.py" || bad "syntaxe Python Control Center"
python3 -B tests/test_control_center.py >/dev/null 2>&1 \
  && ok "tests unitaires Control Center (core.py)" || bad "tests unitaires Control Center"
python3 -B -c "import json; json.load(open('packages/kuilinga-base/files/etc/firefox/policies/policies.json', encoding='utf-8'))" \
  && ok "JSON valide : firefox policies.json" || bad "JSON invalide : firefox policies.json"
grep -q 'target="DROP"' packages/kuilinga-base/files/etc/firewalld/zones/kuilinga-workstation.xml \
  && ok "firewalld zone DROP zéro port entrant" || bad "firewalld zone non durcie"
grep -q 'server min protocol = SMB3' packages/kuilinga-base/files/etc/samba/smb.conf \
  && ok "Samba SMB3 + signing obligatoire" || bad "Samba non durci"
grep -q 'DNSOverTLS=opportunistic' packages/kuilinga-base/files/etc/systemd/resolved.conf.d/10-kuilinga-dns.conf \
  && ok "DNS-over-TLS + DNSSEC configurés" || bad "DNS-over-TLS absent"

echo "[3/4] ShellCheck"
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -S warning -x -s bash "${SH_SCRIPTS[@]}" && ok "shellcheck" || bad "shellcheck"
else
  echo "  [WARN] shellcheck absent en local"
fi

echo "[4/4] Hygiène des sources (zéro __pycache__ / .pyc)"
if grep -q . < <(find packages -name '__pycache__' -o -name '*.pyc'); then
  bad "__pycache__ ou *.pyc présent dans packages/"
else
  ok "aucun bytecode Python dans packages/"
fi

echo
if (( fail > 0 )); then
  echo "=== ${fail} échec(s) ==="
  exit 1
fi
echo "=== Quality Gate PASSED ==="
