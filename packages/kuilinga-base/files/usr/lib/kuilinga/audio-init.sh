#!/usr/bin/env bash
# KuilingaOS — Initialisation sûre des mixeurs ALSA au démarrage (live & installé).
# Démute les sorties audio matérielles sans jamais bloquer le boot (VM headless incluse).
set -euo pipefail

if [[ ! -r /proc/asound/cards ]] || ! command -v amixer >/dev/null 2>&1; then
  exit 0
fi

unmute_control() {
  local card="$1" control="$2" level="$3"
  amixer -q -c "${card}" sset "${control}" "${level}" unmute >/dev/null 2>&1 || true
}

switch_control() {
  local card="$1" control="$2" state="$3"
  amixer -q -c "${card}" sset "${control}" "${state}" >/dev/null 2>&1 || true
}

while read -r card; do
  [[ -n "${card}" ]] || continue
  card_id_file="/proc/asound/card${card}/id"
  if [[ -r "${card_id_file}" ]] && [[ "$(cat "${card_id_file}")" == "pcsp" ]]; then
    continue
  fi

  unmute_control "${card}" "Master" "80%"
  unmute_control "${card}" "Master Mono" "80%"
  unmute_control "${card}" "Front" "80%"
  unmute_control "${card}" "Speaker" "80%"
  unmute_control "${card}" "PCM" "80%"
  unmute_control "${card}" "Headphone" "100%"
  unmute_control "${card}" "DAC" "80%"
  unmute_control "${card}" "Digital" "80%"
  switch_control "${card}" "Master Playback Switch" "on"
  switch_control "${card}" "Speaker" "on"
  switch_control "${card}" "Headphone" "on"
done < <(sed -n -e 's/^[[:space:]]*\([0-7]\)[[:space:]].*/\1/p' /proc/asound/cards)

exit 0
