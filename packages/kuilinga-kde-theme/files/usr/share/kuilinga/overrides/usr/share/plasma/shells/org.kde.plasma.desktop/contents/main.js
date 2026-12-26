loadTemplate("org.kde.plasma.desktop.defaultPanel")

var desktopsArray = desktops();
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = 'org.kde.slideshow';
    desktopsArray[j].currentConfigGroup = ["Wallpaper", "org.kde.slideshow", "General"];
    desktopsArray[j].writeConfig("SlidePaths", ["/usr/share/wallpapers/kuilinga-collection"]);
    desktopsArray[j].writeConfig("SlideInterval", 1800);
    desktopsArray[j].writeConfig("SlideshowMode", 0); // 0 = Aléatoire dans Plasma 6
    desktopsArray[j].currentConfigGroup = ["General"];
    desktopsArray[j].writeConfig("plugin", "org.kde.desktopcontainment");
    // Taille d'icônes bureau compacte (1 = 32 px au lieu de 3 = 64 px par défaut)
    desktopsArray[j].writeConfig("iconSize", 1);
    desktopsArray[j].writeConfig("labelWidth", 1);
    desktopsArray[j].writeConfig("textLines", 2);
}
