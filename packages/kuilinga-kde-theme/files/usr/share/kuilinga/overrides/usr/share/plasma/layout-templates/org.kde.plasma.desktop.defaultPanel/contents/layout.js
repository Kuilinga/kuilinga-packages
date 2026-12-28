var panel = new Panel
var panelScreen = panel.screen

// Enable floating panel for a modern, simple look
panel.floating = true

// Set panel height (42 px : fin, translucide et équilibré)
panel.height = 42

// Restrict horizontal panel to a maximum size of a 21:9 monitor
const maximumAspectRatio = 21/9;
if (panel.formFactor === "horizontal") {
    const geo = screenGeometry(panelScreen);
    const maximumWidth = Math.ceil(geo.height * maximumAspectRatio);

    if (geo.width > maximumWidth) {
        panel.alignment = "center";
        panel.minimumLength = maximumWidth;
        panel.maximumLength = maximumWidth;
    }
}

// 1. Use the reliable KDE launcher, branded with the Kuilinga logo.
var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["General"]
kickoff.writeConfig("icon", "/usr/share/pixmaps/kuilinga-logo.png")

// 2. Keep the app group centered without moving the launcher away from the left.
var leftSpacer = panel.addWidget("org.kde.plasma.panelspacer")
leftSpacer.currentConfigGroup = ["General"]
leftSpacer.writeConfig("expanding", true)

// 3. Icons-only Task Manager (Centered Tasks)
var tasks = panel.addWidget("org.kde.plasma.icontasks")
tasks.currentConfigGroup = ["General"]
tasks.writeConfig("fill", false)
tasks.writeConfig("launchers", [
    "preferred://browser",
    "preferred://filemanager",
    "applications:kuilinga-write.desktop",
    "applications:kuilinga-control-center.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:systemsettings.desktop"
])


// 4. Right Expanding Spacer
var rightSpacer = panel.addWidget("org.kde.plasma.panelspacer")
rightSpacer.currentConfigGroup = ["General"]
rightSpacer.writeConfig("expanding", true)

// 5. Input Method Panel (IME)
var langIds = ["as", "bn", "bo", "brx", "doi", "gu", "hi", "ja", "kn", "ko", "kok", "ks", "lep", "mai", "ml", "mni", "mr", "ne", "or", "pa", "sa", "sat", "sd", "si", "ta", "te", "th", "ur", "vi", "zh_CN", "zh_TW"]
if (langIds.indexOf(languageId) != -1) {
    panel.addWidget("org.kde.plasma.kimpanel");
}

// 6. System Tray, Clock and Show Desktop
panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")
