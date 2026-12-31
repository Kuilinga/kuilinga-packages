# Kuilinga Start Menu Package and ISO Merge Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Publish the custom Kuilinga start menu in the signed theme package, then merge and push the v2 ISO branch while preserving the existing `kuilinga/main` desktop changes.

**Architecture:** `kuilinga-kde-theme` owns and installs the plasmoid and both Plasma layout entry points; the ISO profile stops duplicating package-owned files. The package release is published through its existing GitHub Actions workflow before the ISO `main` branch is pushed to both configured remotes.

**Tech Stack:** Arch Linux PKGBUILD/makepkg, Plasma 6 QML/JavaScript, GitHub Actions, Git.

**Spec:** `kuilinga-packages/docs/superpowers/specs/2026-12-28-kuilinga-start-menu-package-design.md`

## Global Constraints

- Keep all Plasma-owned files in the signed `kuilinga-kde-theme` package; do not duplicate them in ISO `airootfs`.
- Increment `pkgrel` so existing installations can receive the package update.
- Preserve the v2 package's current app launchers, theme, random wallpaper behavior, and unrelated v2 changes.
- Preserve touchpad and desktop changes from `kuilinga/main`.
- Use the existing package signing and publication workflow; do not expose or handle signing secrets.
- Push `kuilinga-iso` `main` only to `origin` and `kuilinga`, without force-push.

## Review Focus

- Package-owned plasmoid/layout files must not also be copied from ISO `airootfs`; package build and ISO quality gates must pass.
- Both the look-and-feel layout and Plasma default-panel template must select `org.kuilinga.startmenu`.
- Removing profile-owned copies must also remove their `profiledef.sh` permissions, while retaining touchpad permissions.
- `pkgrel` must increase so Pacman treats the new package as an update.
- Before each push, confirm the destination `main` has not advanced; never overwrite remote history.

---

### Task 1: Put the custom menu in the theme package

**Files:**
- Create: `kuilinga-packages/packages/kuilinga-kde-theme/files/usr/share/plasma/plasmoids/org.kuilinga.startmenu/metadata.json`
- Create: `kuilinga-packages/packages/kuilinga-kde-theme/files/usr/share/plasma/plasmoids/org.kuilinga.startmenu/contents/ui/main.qml`
- Modify: `kuilinga-packages/packages/kuilinga-kde-theme/PKGBUILD`
- Modify: `kuilinga-packages/packages/kuilinga-kde-theme/files/usr/share/plasma/look-and-feel/org.kuilinga.desktop/contents/layouts/org.kde.plasma.desktop-layout.js`
- Modify: `kuilinga-packages/packages/kuilinga-kde-theme/files/usr/share/kuilinga/overrides/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js`

**Interfaces:**
- Consumes: the custom plasmoid source currently in `kuilinga-iso/make/airootfs/usr/share/plasma/plasmoids/org.kuilinga.startmenu/`.
- Produces: a `kuilinga-kde-theme` package that installs the plasmoid and uses its widget ID in both layout entry points.

- [ ] Move the existing plasmoid source into the package's `files/` tree.
- [ ] Update `PKGBUILD` to install the plasmoid under `/usr/share/plasma/plasmoids/` and increment `pkgrel`.
- [ ] Change both packaged layouts to use `org.kuilinga.startmenu`, preserving current v2 launchers and theme behavior.
- [ ] Build the package and verify its archive contains the plasmoid and both layouts.
- [ ] Run `kuilinga-packages/scripts/quality-gate.sh`.
- [ ] Commit the package change with the required co-author trailer.

### Task 2: Resolve the ISO merge without duplicate ownership

**Files:**
- Modify: `kuilinga-iso/make/profiledef.sh`
- Delete: `kuilinga-iso/make/airootfs/usr/share/plasma/plasmoids/org.kuilinga.startmenu/`
- Resolve: `kuilinga-iso/make/airootfs/usr/share/plasma/look-and-feel/org.kuilinga.desktop/contents/layouts/org.kde.plasma.desktop-layout.js`

**Interfaces:**
- Consumes: the package from Task 1 and the local merge of `feat/v2-packages` with `kuilinga/main`.
- Produces: an ISO profile that gets the menu from the signed package and retains non-package touchpad/desktop changes.

- [ ] Remove the ISO copy of the plasmoid and its `profiledef.sh` permission entries.
- [ ] Resolve the deleted-versus-modified layout conflict in favor of package ownership.
- [ ] Keep the touchpad configuration and other non-conflicting `kuilinga/main` changes.
- [ ] Run the ISO quality gate and confirm the merge has no unresolved paths.
- [ ] Complete the local ISO merge commit with the required co-author trailer.

### Task 3: Publish and verify both repositories

**Files:**
- No additional source changes.

**Interfaces:**
- Consumes: passing package and ISO quality gates.
- Produces: a published signed package update and both ISO remotes advanced to the merged `main`.

- [ ] Push the package `main` change to its configured GitHub remote and verify the signed publication workflow succeeds.
- [ ] Fetch both ISO remotes again and confirm neither `main` advanced unexpectedly.
- [ ] Push ISO `main` to `origin` and `kuilinga` using normal fast-forward pushes.
- [ ] Verify both remote `main` refs match the merged local commit and both worktrees are clean.
