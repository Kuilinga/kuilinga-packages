#!/usr/bin/env bash
# Active globalement les sockets/services utilisateur PipeWire + WirePlumber
# (appelé par 90-kuilinga-audio-units.hook en PostTransaction, indépendant de l'ordre des paquets).
set -euo pipefail

command -v systemctl >/dev/null 2>&1 || exit 0

for unit in pipewire.socket pipewire-pulse.socket wireplumber.service; do
  if [[ -f "/usr/lib/systemd/user/${unit}" ]]; then
    systemctl --global enable "${unit}" >/dev/null 2>&1 || true
  fi
done
