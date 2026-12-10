/* AntarLinuxOS home: the Windows 11 shape, applied to the running shell.
   Every property here is one the Plasma scripting API owns, so a Plasma
   upgrade changes what this looks like at worst, never whether it starts. */
var existingPanels = panels();
var p = existingPanels.length ? existingPanels[0] : new Panel("org.kde.panel");
var oldWidgets = p.widgets();
for (var n = 0; n < oldWidgets.length; n++) { oldWidgets[n].remove(); }
p.location = "bottom";
p.height = 46;
p.alignment = "center";
p.hiding = "none";
p.opacity = "translucent";
p.lengthMode = "fill";
try { p.floating = true; } catch (e) {}

/* start button, then the centred group of running and pinned programs */
var start = p.addWidget("org.kde.plasma.kickoff");
start.currentConfigGroup = ["General"];
start.writeConfig("icon", "antar-start");
start.writeConfig("useCustomButtonImage", true);
start.writeConfig("customButtonImage", "/usr/share/icons/hicolor/48x48/apps/antar-start.png");

var left = p.addWidget("org.kde.plasma.panelspacer");
left.currentConfigGroup = ["General"];
left.writeConfig("expanding", true);

var tasks = p.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
  "applications:firefox.desktop",
  "applications:org.kde.dolphin.desktop",
  "applications:org.kde.konsole.desktop",
  "applications:org.kde.systemsettings.desktop"
]);
tasks.writeConfig("showOnlyCurrentScreen", true);

var right = p.addWidget("org.kde.plasma.panelspacer");
right.currentConfigGroup = ["General"];
right.writeConfig("expanding", true);

var tray = p.addWidget("org.kde.plasma.systemtray");
var clock = p.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("use24hFormat", 2);

/* The wallpaper he chose stays: the green Arabic calligraphy. */
try {
	var ds = desktops();
	for (var i = 0; i < ds.length; i++) {
		ds[i].wallpaperPlugin = "org.kde.image";
		ds[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
		ds[i].writeConfig("Image", "file:///usr/share/backgrounds/antar/00-arabic-green.jpg");
		ds[i].reloadConfig();
	}
} catch (e) {}
