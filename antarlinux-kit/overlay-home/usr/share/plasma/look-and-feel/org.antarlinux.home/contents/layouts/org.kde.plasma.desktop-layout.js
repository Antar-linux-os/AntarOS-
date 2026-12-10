// First-run layout, called by Plasma during startup after outputs are added.
var desktopList = desktopsForActivity(currentActivity());
for (var i = 0; i < desktopList.length; i++) {
    var desktop = desktopList[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "file:///usr/share/backgrounds/antar/00-arabic-green.jpg");
}

// Use the panel template shipped by this exact Plasma version to isolate
// session/rendering from our panel customizations. Keep the original wallpaper.
loadTemplate("org.kde.plasma.desktop.defaultPanel");
