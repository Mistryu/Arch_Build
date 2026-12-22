// Small section title in the quick panel ("SOUND", "NOTIFICATIONS"...).
import QtQuick
import qs

Text {
    color: Theme.muted
    font.family: Theme.font; font.pixelSize: 11; font.bold: true
    font.capitalization: Font.AllUppercase
    textFormat: Text.PlainText   // may hold a player name an app chose ("Playing · <name>")
}
