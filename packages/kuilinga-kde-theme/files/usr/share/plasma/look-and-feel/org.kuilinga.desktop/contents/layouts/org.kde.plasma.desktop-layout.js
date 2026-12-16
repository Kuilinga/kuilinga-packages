// Thème KuilingaOS v2 — Panneau flottant moderne Emerald Dark
var panel = new Panel
panel.floating = true
panel.height = 44
panel.location = "bottom"

// Menu démarrer Kuilinga avec son logo
var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["General"]
kickoff.writeConfig("icon", "/usr/share/pixmaps/kuilinga-logo.png")

// Dock centré (Taskbar centré grâce aux spacers)
panel.addWidget("org.kde.plasma.panelspacer")
var tasks = panel.addWidget("org.kde.plasma.icontasks")
tasks.currentConfigGroup = ["General"]
tasks.writeConfig("fill", false)
tasks.writeConfig("launchers", [
    "preferred://browser",
    "preferred://filemanager",
    "applications:kuilinga-office.desktop",
    "applications:kuilinga-control-center.desktop",
    "applications:systemsettings.desktop"
])
panel.addWidget("org.kde.plasma.panelspacer")

panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")

var desktopsArray = desktops();
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = 'org.kde.image';
    desktopsArray[j].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktopsArray[j].writeConfig("Image", "/usr/share/wallpapers/kuilinga/1.png");
    desktopsArray[j].currentConfigGroup = ["General"];
    desktopsArray[j].writeConfig("plugin", "org.kde.desktopcontainment");
    desktopsArray[j].writeConfig("url", "desktop:/");
    // Icônes bureau équilibrées (1 = 32 px au lieu de 3 = 64 px par défaut)
    desktopsArray[j].writeConfig("iconSize", 1);
    desktopsArray[j].writeConfig("labelWidth", 1);
    desktopsArray[j].writeConfig("textLines", 2);
}
