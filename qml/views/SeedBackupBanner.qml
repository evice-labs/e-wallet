import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Rectangle {
    id: banner

    signal openBackupModal

    implicitHeight: Math.max(48, rowLayout.implicitHeight + 16)
    radius: theme.radiusCard
    color: Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.12)
    border.color: Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.45)
    border.width: 1

    Theme {
        id: theme
    }

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        spacing: 12

        Rectangle {
            width: 22
            height: 22
            radius: 11
            color: Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.22)
            Layout.alignment: Qt.AlignVCenter

            Text {
                anchors.centerIn: parent
                text: "!"
                color: theme.accentOrange
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeSmall
                font.weight: Font.Bold
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: "Recovery phrase not backed up yet"
                color: theme.textPrimary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: "Write down your 24-word recovery phrase offline so you can restore your vault anytime."
                color: theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeTiny
                wrapMode: Text.WordWrap
            }
        }

        Button {
            text: "Back Up Now"
            isCompact: true
            isPrimary: true
            isFlat: true
            customHeight: 30
            onClicked: banner.openBackupModal()
        }
    }
}
