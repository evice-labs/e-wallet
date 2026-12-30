import QtQuick
import "../theme"

Rectangle {
    id: control

    property alias text: input.text
    property alias cursorPosition: input.cursorPosition
    property alias inputItem: input
    property string placeholder: "Enter text..."
    property string label: ""
    property int echoMode: TextInput.Normal
    property bool readOnly: false
    property bool useSurfaceFill: false
    property alias validator: input.validator
    signal accepted
    signal textEdited

    implicitWidth: 320
    implicitHeight: control.label.length > 0 ? 58 : 36

    radius: theme.radiusSmall
    color: control.useSurfaceFill ? theme.bgInputFrameless : theme.bgInsetTrough
    border.color: input.activeFocus ? theme.borderActive : "transparent"
    border.width: input.activeFocus ? 1.5 : 0

    Theme {
        id: theme
    }

    Column {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: control.label.length > 0 ? 6 : 6
        anchors.bottomMargin: control.label.length > 0 ? 6 : 6
        spacing: 2

        Text {
            text: control.label
            color: theme.textSecondary
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
            visible: control.label.length > 0
        }

        TextInput {
            id: input
            width: parent.width
            height: 24
            color: theme.textPrimary
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeBody
            echoMode: control.echoMode
            readOnly: control.readOnly
            clip: true
            verticalAlignment: TextInput.AlignVCenter
            onAccepted: control.accepted()
            onTextEdited: control.textEdited()

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: control.placeholder
                color: theme.textMuted
                font: input.font
                visible: !input.text && !input.activeFocus
            }
        }
    }
}
