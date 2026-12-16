// Thème KuilingaOS v2 — Dock flottant fin (42 px) + Bureau épuré + Fonds aléatoires
var panel = new Panel
panel.floating = true
panel.height = 42
panel.location = "bottom"

// Menu démarrer Kuilinga avec son logo
var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["General"]
kickoff.writeConfig("icon", "/usr/share/pixmaps/kuilinga-logo.png")

// Dock centré : garde tous les raccourcis des outils essentiels dans la barre
panel.addWidget("org.kde.plasma.panelspacer")
var tasks = panel.addWidget("org.kde.plasma.icontasks")
tasks.currentConfigGroup = ["General"]
tasks.writeConfig("fill", false)
tasks.writeConfig("launchers", [
    "preferred://browser",
    "preferred://filemanager",
    "applications:kuilinga-office.desktop",
    "applications:kuilinga-control-center.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:systemsettings.desktop"
])
panel.addWidget("org.kde.plasma.panelspacer")

panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")

// Bureau épuré avec sélection aléatoire de fond d'écran depuis kuilinga-collection
var desktopsArray = desktops();
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = 'org.kde.slideshow';
    desktopsArray[j].currentConfigGroup = ["Wallpaper", "org.kde.slideshow", "General"];
    desktopsArray[j].writeConfig("SlidePaths", ["/usr/share/wallpapers/kuilinga-collection"]);
    desktopsArray[j].writeConfig("SlideInterval", 1800);
    desktopsArray[j].writeConfig("SlideshowMode", 0); // 0 = Aléatoire dans Plasma 6
    desktopsArray[j].currentConfigGroup = ["General"];
    desktopsArray[j].writeConfig("plugin", "org.kde.desktopcontainment");
    desktopsArray[j].writeConfig("url", "desktop:/");
    // Icônes bureau compactes (1 = 32 px) — bureau propre sans surcharge
    desktopsArray[j].writeConfig("iconSize", 1);
    desktopsArray[j].writeConfig("labelWidth", 1);
    desktopsArray[j].writeConfig("textLines", 2);
}
