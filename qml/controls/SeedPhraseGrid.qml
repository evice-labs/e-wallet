import QtQuick
import QtQuick.Layouts
import "../theme"

InsetPanel {
    id: root

    property var words: []

    implicitWidth: Math.max(320, seedGrid.implicitWidth + 32)
    implicitHeight: Math.max(180, seedGrid.implicitHeight + 32)

    Theme {
        id: theme
    }

    GridLayout {
        id: seedGrid
        anchors.centerIn: parent
        columns: root.width > 0 && root.width < 390 ? 2 : 3
        rowSpacing: 12
        columnSpacing: 24

        Repeater {
            model: root.words
            delegate: Row {
                Layout.preferredWidth: 120
                Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
                spacing: 6

                Text {
                    text: (index + 1) + "."
                    color: theme.textMuted
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeSmall
                    width: 24
                    horizontalAlignment: Text.AlignRight
                }

                Text {
                    text: modelData
                    color: theme.textPrimary
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeBody
                    font.weight: Font.Bold
                }
            }
        }
    }
}
