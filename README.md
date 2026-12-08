# KuilingaOS Packages (`kuilinga-packages`) — Architecture v2

Monorepo modulaire des outils, thèmes et configurations **KuilingaOS**, compilés en vrais paquets Arch Linux (`.pkg.tar.zst`) et publiés gratuitement sous forme de dépôt `pacman` sur **GitHub Pages**.

## Paquets isolés

| Paquet | Rôle |
| :--- | :--- |
| `kuilinga-base` | Socle système, durcissement `sysctl`, MAC/IPv6 privacy, `pwquality`, ZRAM, polices métriques |
| `kuilinga-kde-theme` | Thème KDE Plasma 6 **Emerald Dark**, Look-and-Feel, Splash QML, Plymouth (avec prompt LUKS), SDDM, Konsole, fond d'écran |
| `kuilinga-office-branding` | Lanceurs `kuilinga-{office,word,excel,powerpoint,pdf}` (Wayland XWayland + garde VM), logos SVG OnlyOffice 10.0, mode sombre/FR, MIME OpenDocument |
| `kuilinga-control-center` | Centre de Contrôle KuilingaOS (prêt pour migration Qt6/QML natif en v2) |
| `kuilinga-installer` | Installateur hors-ligne avec dual-boot (rollback GPT/EFI auto) et chiffrement LUKS |
| `kuilinga-live` | Session Live uniquement — supprimé proprement par `pacman -Rdd kuilinga-live` à la fin de l'installation |

## Commandes locales (Arch Linux)

```bash
./scripts/quality-gate.sh   # Lint, syntaxe, FHS, shellcheck, Python
./scripts/build-all.sh      # Compile les 6 paquets dans repo/x86_64/ + kuilinga.db.tar.zst
```

## Publication gratuite sur GitHub Pages

1. Crée le dépôt GitHub `TALLHAMADOU/kuilinga-packages` et pousse `main`.
2. Dans **Settings → Pages → Source**, sélectionne **GitHub Actions**.
3. *(Optionnel recommandé)* Ajoute les secrets `KUILINGA_GPG_PRIVATE_KEY` et `KUILINGA_GPG_KEY_ID` pour activer la signature GPG automatique.
4. Le dépôt `pacman` est immédiatement disponible à :
   `https://tallhamadou.github.io/kuilinga-packages/$arch`
