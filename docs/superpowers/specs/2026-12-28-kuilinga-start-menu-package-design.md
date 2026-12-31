# Kuilinga start menu package design

## Intent

Make the custom Kuilinga start menu work in both the live ISO and installed systems, while keeping Plasma files owned by the signed `kuilinga-kde-theme` package.

## Approaches

- Keep the changed layout script in `kuilinga-iso/airootfs`: rejected because the theme package already owns that path, risking a pacman file conflict.
- Drop the menu changes from `kuilinga/main`: rejected because the operator asked to retain that commit.
- Move the start-menu plasmoid and layout change into `kuilinga-kde-theme`: selected because the package is the existing owner and can deliver updates to installed systems.

## Scope and constraints

Add the plasmoid sources to the theme package, update its packaged layout to use the custom widget and retain the desktop-layout adjustments, and increment `pkgrel`. Remove the duplicated plasmoid files and permissions from the ISO profile; keep the unrelated touchpad and desktop changes from `kuilinga/main`.

Run the package and ISO quality gates before publishing. Publishing `kuilinga-packages` `main` triggers the existing signed repository workflow; after it succeeds, finish the ISO merge and push `main` to both configured remotes. Do not expose or handle signing secrets directly.
