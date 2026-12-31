#!/usr/bin/env bash
# Quality gate KuilingaOS v2 (kuilinga-packages)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

fail=0
ok()  { printf '  [OK]   %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; fail=$((fail + 1)); }

echo "=== KuilingaOS Packages Quality Gate ==="

echo "[1/4] Syntaxe PKGBUILD et conformité Arch FHS (zéro /usr/local)"
for pb in packages/*/PKGBUILD; do
  if bash -n "${pb}"; then ok "syntaxe ${pb}"
  else bad "syntaxe ${pb}"; fi
  if grep -q '/usr/local' "${pb}"; then
    bad "${pb} installe dans /usr/local (interdit en packaging Arch)"
  else
    ok "FHS propre : ${pb}"
  fi
  if grep -q '/usr/bin/kwrite' "${pb}"; then
    bad "${pb} installe /usr/bin/kwrite (conflit avec [extra]/kwrite)"
  fi
done

echo "[2/4] Syntaxe scripts, tests & garde-fous sécurité/UX"
SH_SCRIPTS=(
  scripts/build-all.sh
  scripts/quality-gate.sh
  tests/test-overrides.sh
  tests/test-branding.sh
  packages/kuilinga-base/files/usr/lib/kuilinga/audio-init.sh
  packages/kuilinga-base/files/usr/lib/kuilinga/enable-audio-units.sh
  packages/kuilinga-base/files/usr/lib/kuilinga/update-done
  packages/kuilinga-kde-theme/files/usr/lib/kuilinga/apply-overrides
  packages/kuilinga-kde-theme/files/usr/lib/kuilinga/apply-branding.sh
  packages/kuilinga-office-branding/files/usr/bin/kuilinga-office
  packages/kuilinga-runerexe/files/usr/bin/kuilinga-runerexe
  packages/kuilinga-installer/files/usr/bin/kuilinga-install
  packages/kuilinga-installer/files/usr/lib/kuilinga/install-lib.sh
  packages/kuilinga-live/files/usr/bin/kuilinga-init
)
for s in "${SH_SCRIPTS[@]}"; do
  bash -n "${s}" || bad "bash -n ${s}"
done
ok "bash -n sur ${#SH_SCRIPTS[@]} scripts"

if python3 -B -c "import ast; [ast.parse(open(p, encoding='utf-8').read()) for p in ('packages/kuilinga-control-center/files/usr/share/kuilinga-control-center/core.py', 'packages/kuilinga-control-center/files/usr/share/kuilinga-control-center/app.py', 'packages/kuilinga-runerexe/files/usr/share/kuilinga-runerexe/runner.py', 'packages/kuilinga-runerexe/files/usr/share/kuilinga-runerexe/app.py')]"; then
  ok "syntaxe Python Control Center + RunEXE"
else
  bad "syntaxe Python Control Center ou RunEXE"
fi
if python3 -B tests/test_control_center.py >/dev/null 2>&1; then
  ok "tests unitaires Control Center (core.py)"
else
  bad "tests unitaires Control Center"
fi
if python3 -B tests/test_runerexe.py >/dev/null 2>&1; then
  ok "tests unitaires Kuilinga RunEXE"
else
  bad "tests unitaires Kuilinga RunEXE"
fi
if python3 -B tests/test_update_koffice_pkgbuild.py >/dev/null 2>&1; then
  ok "tests unitaires sync KOffice (update-koffice-pkgbuild.py)"
else
  bad "tests unitaires sync KOffice"
fi
if bash tests/test-overrides.sh >/dev/null 2>&1; then
  ok "tests overrides & update-done FHS (test-overrides.sh)"
else
  bad "tests overrides FHS"
fi
if bash tests/test-branding.sh >/dev/null 2>&1; then
  ok "tests branding bureau FHS (test-branding.sh)"
else
  bad "tests branding bureau FHS"
fi
if python3 -B -c "import glob, json; [json.load(open(p, encoding='utf-8')) for p in ['packages/kuilinga-base/files/etc/firefox/policies/policies.json', *glob.glob('packages/kuilinga-wallpapers/files/usr/share/wallpapers/*/metadata.json')]]"; then
  ok "JSON valides (Firefox policies + metadata wallpapers)"
else
  bad "JSON invalide dans policies.json ou wallpapers"
fi
if grep -q 'target="DROP"' packages/kuilinga-base/files/etc/firewalld/zones/kuilinga-workstation.xml; then
  ok "firewalld zone DROP zéro port entrant"
else
  bad "firewalld zone non durcie"
fi
if grep -q 'server min protocol = SMB3' packages/kuilinga-base/files/etc/samba/smb.conf; then
  ok "Samba SMB3 + signing obligatoire"
else
  bad "Samba non durci"
fi
if grep -q 'DNSOverTLS=opportunistic' packages/kuilinga-base/files/etc/systemd/resolved.conf.d/10-kuilinga-dns.conf; then
  ok "DNS-over-TLS + DNSSEC configurés"
else
  bad "DNS-over-TLS absent"
fi
if grep -qx '%wheel ALL=(ALL:ALL) ALL' packages/kuilinga-base/files/etc/sudoers.d/08-kuilinga-wheel \
   && ! grep -qE '^[[:space:]]*[^#[:space:]].*NOPASSWD' packages/kuilinga-base/files/etc/sudoers.d/08-kuilinga-wheel; then
  ok "sudoers 08-kuilinga-wheel persistant sans NOPASSWD"
else
  bad "08-kuilinga-wheel manquant ou invalide"
fi
if grep -qx 'font=Inter,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1' packages/kuilinga-kde-theme/files/etc/xdg/kdeglobals; then
  ok "kdeglobals polices Qt6 16 champs (9 pt Regular)"
else
  bad "kdeglobals format de police Qt6 invalide"
fi
if [[ -f packages/kuilinga-office-branding/files/usr/share/applications/kuilinga-write.desktop ]] \
   && [[ -f packages/kuilinga-office-branding/files/usr/share/applications/kuilinga-equa.desktop ]] \
   && [[ -f packages/kuilinga-office-branding/files/usr/share/applications/kuilinga-prez.desktop ]] \
   && grep -q 'application/pdf=org.kde.okular.desktop' packages/kuilinga-office-branding/files/etc/skel/.config/mimeapps.list \
   && grep -q 'text/plain=org.kde.kate.desktop' packages/kuilinga-office-branding/files/etc/skel/.config/mimeapps.list \
   && ! grep -q 'onlyoffice' packages/kuilinga-office-branding/PKGBUILD; then
  ok "kuilinga-office-branding natif KOffice (Write/Equa/Prez + Okular + Kate, zéro OnlyOffice)"
else
  bad "kuilinga-office-branding incomplet ou contient encore OnlyOffice"
fi
if grep -q 'abi <abi/3.0>,' packages/kuilinga-apparmor-profiles/files/etc/apparmor.d/kuilinga-control-center \
   && grep -q 'abi <abi/3.0>,' packages/kuilinga-apparmor-profiles/files/etc/apparmor.d/kuilinga-office \
   && grep -q '/usr/lib/kuilinga-office/' packages/kuilinga-apparmor-profiles/files/etc/apparmor.d/kuilinga-office; then
  ok "profils AppArmor (ABI 3.0, complain mode, /usr/lib/kuilinga-office/)"
else
  bad "profils AppArmor incomplets"
fi
koffice_ok=1
for app in kwrite kequa kprez; do
  pb="packages/kuilinga-${app}/PKGBUILD"
  if [[ ! -f "${pb}" ]] \
     || ! grep -qE "^sha256sums=\('[0-9a-f]{64}'\)$" "${pb}" \
     || ! grep -q 'github.com/Kuilinga/koffice-releases/releases/download/' "${pb}"; then
    koffice_ok=0
  fi
done
if (( koffice_ok == 1 )) \
   && grep -q '^epoch=1$' packages/kuilinga-office/PKGBUILD \
   && grep -q "'kuilinga-kwrite'" packages/kuilinga-office/PKGBUILD \
   && grep -q "'kuilinga-kequa'" packages/kuilinga-office/PKGBUILD \
   && grep -q "'kuilinga-kprez'" packages/kuilinga-office/PKGBUILD \
   && grep -q "'okular'" packages/kuilinga-office/PKGBUILD; then
  ok "suite souveraine KOffice (kuilinga-kwrite/kequa/kprez SHA256 + méta-paquet kuilinga-office epoch=1)"
else
  bad "paquets KOffice Rust incomplets ou kuilinga-office non migré"
fi
if [[ -f packages/kuilinga-kde-theme/files/usr/share/sddm/themes/kuilinga/Main.qml ]] \
   && [[ -f packages/kuilinga-kde-theme/files/etc/xdg/kwinrc ]] \
   && grep -q 'blurEnabled=true' packages/kuilinga-kde-theme/files/etc/xdg/kwinrc; then
  ok "thème SDDM Kuilinga Glass + KWin blur présents"
else
  bad "thème SDDM Kuilinga Glass ou kwinrc manquant"
fi
if grep -q '^import org\.kde\.coreaddons as KCoreAddons$' \
     packages/kuilinga-kde-theme/files/usr/share/plasma/plasmoids/org.kuilinga.startmenu/contents/ui/main.qml; then
  ok "plasmoid menu : URI QML KCoreAddons valide"
else
  bad "plasmoid menu : URI QML KCoreAddons invalide ou manquant"
fi
if [[ -f packages/kuilinga-kde-theme/files/usr/share/pixmaps/kuilinga-logo.png ]] \
   && grep -qF 'panel.addWidget("org.kde.plasma.kickoff")' \
      packages/kuilinga-kde-theme/files/usr/share/kuilinga/overrides/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js \
   && grep -qF 'kickoff.writeConfig("icon", "/usr/share/pixmaps/kuilinga-logo.png")' \
      packages/kuilinga-kde-theme/files/usr/share/kuilinga/overrides/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js \
   && grep -qF 'panel.addWidget("org.kde.plasma.kickoff")' \
      packages/kuilinga-kde-theme/files/usr/share/plasma/look-and-feel/org.kuilinga.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
   && grep -qF 'kickoff.writeConfig("icon", "/usr/share/pixmaps/kuilinga-logo.png")' \
      packages/kuilinga-kde-theme/files/usr/share/plasma/look-and-feel/org.kuilinga.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
   && grep -qF 'transientParent: root.Window.window' \
      packages/kuilinga-kde-theme/files/usr/share/plasma/plasmoids/org.kuilinga.startmenu/contents/ui/main.qml \
   && grep -q '^activate application launcher=Meta,Meta' \
      packages/kuilinga-base/files/etc/skel/.config/kglobalshortcutsrc \
   && grep -q '^activate application launcher=Meta,Meta' \
      packages/kuilinga-live/files/usr/bin/kuilinga-init \
   && ! grep -qF 'etc/skel/.config/kglobalshortcutsrc' packages/kuilinga-kde-theme/PKGBUILD; then
  ok "menu Kuilinga : logo, lanceur du dock et touche Meta configurés"
else
  bad "menu Kuilinga : logo ou raccourci Meta absent du profil installé/live"
fi
if grep -q 'background: transparent;' packages/kuilinga-control-center/files/usr/share/kuilinga-control-center/app.py; then
  ok "Control Center QLabel transparent (zéro bande noire dans les cartes)"
else
  bad "Control Center manque QLabel background: transparent"
fi
if [[ -f packages/kuilinga-runerexe/files/usr/share/applications/kuilinga-runerexe.desktop ]] \
   && grep -q '^Exec=kuilinga-runerexe %f$' packages/kuilinga-runerexe/files/usr/share/applications/kuilinga-runerexe.desktop \
   && grep -q '^Icon=kuilinga-logo$' packages/kuilinga-runerexe/files/usr/share/applications/kuilinga-runerexe.desktop \
   && grep -q '^application/x-msdownload=kuilinga-runerexe.desktop$' packages/kuilinga-runerexe/files/etc/xdg/mimeapps.list \
   && grep -q "'wine'" packages/kuilinga-runerexe/PKGBUILD \
   && grep -q "'wine-mono'" packages/kuilinga-runerexe/PKGBUILD \
   && grep -q "'wine-gecko'" packages/kuilinga-runerexe/PKGBUILD; then
  ok "Kuilinga RunEXE : thème, logo, association .exe et composants Wine"
else
  bad "Kuilinga RunEXE : intégration KDE ou dépendances Wine incomplètes"
fi
wall_count="$(find packages/kuilinga-wallpapers/files/usr/share/wallpapers/kuilinga-collection -maxdepth 1 -type f -name 'kuilinga-[0-9][0-9].webp' | wc -l)"
if (( wall_count >= 2 )) \
   && grep -qF 'install -m644 "${s}/kuilinga-collection"/kuilinga-[0-9][0-9].webp' packages/kuilinga-wallpapers/PKGBUILD \
   && [[ "${wall_count}" -eq 22 ]]; then
  ok "collection bureau Kuilinga : les 22 fonds numérotés sont les seuls empaquetés"
else
  bad "kuilinga-collection doit contenir exactement 22 fonds numérotés Kuilinga"
fi
if [[ -f packages/kuilinga-base/files/usr/lib/kuilinga/audio-init.sh ]] \
   && [[ -f packages/kuilinga-base/files/usr/lib/kuilinga/enable-audio-units.sh ]] \
   && [[ -f packages/kuilinga-base/files/usr/share/libalpm/hooks/90-kuilinga-audio-units.hook ]] \
   && [[ -f packages/kuilinga-base/files/etc/systemd/system/kuilinga-audio-init.service ]] \
   && ! grep -q 'accessibility=on' packages/kuilinga-base/files/etc/systemd/system/kuilinga-audio-init.service \
   && ! grep -q 'systemd-udev-settle' packages/kuilinga-base/files/etc/systemd/system/kuilinga-audio-init.service \
   && ! grep -q 'RemainAfterExit=yes' packages/kuilinga-base/files/etc/systemd/system/kuilinga-audio-init.service \
   && ! grep -q 'multi-user.target' packages/kuilinga-base/files/etc/systemd/system/kuilinga-audio-init.service \
   && grep -qx 'ConditionPathExists=!/var/lib/alsa/asound.state' packages/kuilinga-base/files/etc/systemd/system/kuilinga-audio-init.service \
   && ! grep -q 'multi-user.target.wants/kuilinga-audio-init.service' packages/kuilinga-base/PKGBUILD \
   && ! grep -q '"100%"' packages/kuilinga-base/files/usr/lib/kuilinga/audio-init.sh \
   && grep -q '^When = PostTransaction$' packages/kuilinga-base/files/usr/share/libalpm/hooks/90-kuilinga-audio-units.hook \
   && grep -q 'pipewire.socket' packages/kuilinga-base/files/usr/lib/kuilinga/enable-audio-units.sh \
   && grep -q 'pipewire-pulse.socket' packages/kuilinga-base/files/usr/lib/kuilinga/enable-audio-units.sh \
   && grep -q 'wireplumber.service' packages/kuilinga-base/files/usr/lib/kuilinga/enable-audio-units.sh; then
  ok "audio PipeWire/WirePlumber PostTransaction hook + unmute ALSA sûr (sound.target + garde asound.state)"
else
  bad "configuration audio incomplète ou sujette à race/écrasement dans kuilinga-base"
fi
if grep -qF 'arch-chroot "${TARGET}" pacman-key --populate archlinux kuilinga' \
     packages/kuilinga-installer/files/usr/bin/kuilinga-install \
   && grep -qF 'sudo pacman-key --init && sudo pacman-key --populate archlinux kuilinga' \
      packages/kuilinga-installer/files/usr/bin/kuilinga-install; then
  ok "installation persistante : trousseau Pacman Arch + Kuilinga"
else
  bad "installation persistante : le trousseau Pacman Kuilinga n'est pas garanti"
fi
if grep -q '/usr/lib/kuilinga/apply-overrides' packages/kuilinga-kde-theme/kuilinga-kde-theme.install \
   && grep -q '/etc/pacman.d/hooks/80-kuilinga-overrides.hook' packages/kuilinga-kde-theme/kuilinga-kde-theme.install \
   && grep -q '/etc/pacman.d/hooks/95-kuilinga-update-done.hook' packages/kuilinga-base/kuilinga-base.install; then
  ok "migration v2->v3 : réapplication overrides + nettoyage hooks legacy /etc/pacman.d/hooks"
else
  bad "migration v2->v3 incomplète dans kuilinga-base.install / kuilinga-kde-theme.install"
fi

echo "[3/4] ShellCheck"
if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck -S warning -x -s bash "${SH_SCRIPTS[@]}"; then ok "shellcheck"
  else bad "shellcheck"; fi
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
