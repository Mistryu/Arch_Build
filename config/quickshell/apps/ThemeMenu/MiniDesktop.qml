// A small mock-up of this desktop in one theme's colours: the real current
// wallpaper, the bar (design B), two tiled windows with the window border
// (a terminal and Neovim) and a notification. Drawn at 1920x1080 and scaled
// down to the card: bar and borders as on the real desktop; the Neovim window
// is shorter than a real tile so some wallpaper shows.
import QtQuick

Item {
    id: root

    property var c: ({})          // palette: { background: "#..", accent: "#..", ... }
    property string wallpaper: "" // image path
    property string themeName: ""
    property string fontFamily: "JetBrainsMono Nerd Font"
    // The theme menu shows this in a slanted frame that cuts the top left and
    // bottom right corners: how far (in the 1920-wide drawing) to stay away.
    property real cornerCut: 0

    function col(key) { return root.c[key] || "#808080" }
    // One coloured piece of a line (rich text).
    function sp(key, txt) {
        return "<font color='" + col(key) + "'>" + txt.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</font>"
    }

    clip: true

    Item {
        id: canvas
        width: 1920
        height: 1080
        transform: Scale { xScale: root.width / 1920; yScale: root.height / 1080 }

        Rectangle { anchors.fill: parent; color: root.col("background") }
        Image {
            anchors.fill: parent
            source: root.wallpaper ? "file://" + root.wallpaper : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: 1280
        }

        // ---- Bar ------------------------------------------------------------
        Rectangle {
            id: bar
            width: parent.width; height: 30
            color: root.col("darker_background")
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.col("border") }
            Row {
                x: 14 + root.cornerCut; anchors.verticalCenter: parent.verticalCenter; spacing: 22
                Text { text: ""; color: root.col("accent"); font.family: root.fontFamily; font.pixelSize: 17 }
                Repeater {
                    model: 5
                    Text {
                        required property int index
                        text: index + 1
                        color: index === 0 ? root.col("foreground") : root.col("muted")
                        font.family: root.fontFamily; font.pixelSize: 15
                        Rectangle {
                            visible: index === 0
                            anchors.top: parent.bottom; anchors.topMargin: 3
                            width: parent.width + 8; x: -4; height: 2; color: root.col("accent")
                        }
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                text: "Monday 14:28"
                color: root.col("foreground"); font.family: root.fontFamily; font.pixelSize: 15
            }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.RichText
                text: root.sp("foreground", "US    60%      ") + root.sp("green", " 82%")
                font.family: root.fontFamily; font.pixelSize: 15
            }
        }

        // ---- Left window: terminal (focused: accent border) -----------------
        Rectangle {
            x: 0; y: 30; width: 960; height: 1050
            color: root.col("background")
            border.width: 2; border.color: root.col("accent")
            Column {
                x: 28; y: 24; spacing: 10
                Repeater {
                    model: [
                        root.sp("cyan", "~/Projects/Arch_Build") + root.sp("foreground", " on ") + root.sp("magenta", " main") + root.sp("red", " [!?]"),
                        root.sp("green", "❯ ") + root.sp("foreground", "ls"),
                        root.sp("blue", "config  docs  extras  modules  ") + root.sp("foreground", "README.md  packages.txt"),
                        root.sp("green", "❯ ") + root.sp("foreground", "git status -s"),
                        root.sp("yellow", " M ") + root.sp("foreground", "config/hypr/looknfeel.lua"),
                        root.sp("green", " A ") + root.sp("foreground", "modules/theme/themectl"),
                        root.sp("red", "?? ") + root.sp("foreground", "notes.md"),
                        root.sp("green", "❯ ") + root.sp("foreground", "themectl set ") + root.sp("accent", root.themeName),
                        root.sp("muted", "themectl: switched"),
                        root.sp("green", "❯ ") + root.sp("foreground", "│")
                    ]
                    Text {
                        required property string modelData
                        text: modelData
                        textFormat: Text.RichText
                        font.family: root.fontFamily; font.pixelSize: 24
                    }
                }
            }
        }

        // ---- Right window: Neovim (inactive: border colour). Shorter than a
        // real tile, so the wallpaper shows below it. ------------------------
        Rectangle {
            x: 960; y: 30; width: 960; height: 600
            color: root.col("background")
            border.width: 2; border.color: root.col("border")
            Column {
                x: 20; y: 24; spacing: 10
                Repeater {
                    model: [
                        root.sp("muted", " 1  ") + root.sp("muted", "-- looknfeel.lua"),
                        root.sp("muted", " 2  ") + root.sp("magenta", "local ") + root.sp("foreground", "theme = ") + root.sp("blue", "require") + root.sp("foreground", "(") + root.sp("green", "\"theme\"") + root.sp("foreground", ")"),
                        root.sp("muted", " 3  "),
                        root.sp("muted", " 4  ") + root.sp("magenta", "function ") + root.sp("blue", "apply") + root.sp("foreground", "(name)"),
                        root.sp("muted", " 5  ") + root.sp("magenta", "  if ") + root.sp("foreground", "name == ") + root.sp("orange", "nil") + root.sp("magenta", " then"),
                        root.sp("muted", " 6  ") + root.sp("magenta", "    return ") + root.sp("orange", "false"),
                        root.sp("muted", " 7  ") + root.sp("magenta", "  end"),
                        root.sp("muted", " 8  ") + root.sp("foreground", "  hl.") + root.sp("blue", "config") + root.sp("foreground", "({ gaps = ") + root.sp("orange", "0") + root.sp("foreground", " })"),
                        root.sp("muted", " 9  ") + root.sp("magenta", "end"),
                        root.sp("muted", "10  ") + root.sp("muted", "-- TODO: ") + root.sp("yellow", "rounding")
                    ]
                    Text {
                        required property string modelData
                        text: modelData
                        textFormat: Text.RichText
                        font.family: root.fontFamily; font.pixelSize: 24
                    }
                }
            }
            // status line
            Rectangle {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 2
                x: 2; width: parent.width - 4; height: 34
                color: root.col("lighter_background")
                Rectangle {
                    width: 120; height: parent.height; color: root.col("accent")
                    Text { anchors.centerIn: parent; text: "NORMAL"; color: root.col("background"); font.family: root.fontFamily; font.pixelSize: 18; font.bold: true }
                }
                Text {
                    x: 136; anchors.verticalCenter: parent.verticalCenter
                    text: "looknfeel.lua"; color: root.col("foreground"); font.family: root.fontFamily; font.pixelSize: 18
                }
            }
        }

        // ---- Notification ----------------------------------------------------
        Rectangle {
            x: 1920 - 520 - root.cornerCut; y: 1080 - 150; width: 500; height: 120
            color: root.col("background")
            border.width: 2; border.color: root.col("border")
            Column {
                x: 22; y: 20; spacing: 10
                Text { text: "Theme preview"; color: root.col("foreground"); font.family: root.fontFamily; font.pixelSize: 24; font.bold: true }
                Text { text: root.themeName; color: root.col("dark_foreground"); font.family: root.fontFamily; font.pixelSize: 20 }
            }
        }
    }
}
