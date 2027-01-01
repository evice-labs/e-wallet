import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: overlay

    anchors.fill: parent
    visible: opacity > 0
    opacity: 0
    z: 200

    property string title: "Modal Title"
    property string subtitle: ""
    property int dialogWidth: 480
    property int dialogHeight: 400
    property bool dismissible: true
    readonly property real chromeHeight: 81 + headerRow.implicitHeight

    signal closed

    default property alias content: contentContainer.data

    Theme {
        id: theme
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutQuad
        }
    }

    function open() {
        overlay.opacity = 1.0;
    }

    function close() {
        overlay.opacity = 0.0;
        overlay.closed();
    }

    // Backdrop with Gaussian blur / dim effect
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0.0, 0.0, 0.0, 0.72)

        MouseArea {
            anchors.fill: parent
            enabled: overlay.visible
            hoverEnabled: true
            preventStealing: true
            acceptedButtons: Qt.AllButtons
            onWheel: wheel => {
                wheel.accepted = true;
            }
            onClicked: {
                if (overlay.dismissible) {
                    overlay.close();
                }
            }
        }

        WheelHandler {
            enabled: overlay.visible
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                event.accepted = true;
            }
        }
    }

    // Tactile Modal Card Dialog
    Rectangle {
        id: dialogCard
        width: Math.min(parent.width - 40, overlay.dialogWidth)
        height: Math.min(parent.height - 40, overlay.dialogHeight)
        anchors.centerIn: parent
        radius: 12
        color: theme.bgCanvas
        border.color: theme.borderSubtle
        border.width: 1
        clip: true

        // Eat clicks, hover, and wheel events inside modal dialog
        MouseArea {
            anchors.fill: parent
            enabled: overlay.visible
            hoverEnabled: true
            preventStealing: true
            onWheel: wheel => {
                wheel.accepted = true;
            }
            onPressed: dialogCard.forceActiveFocus()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 16

            // Modal Header
            RowLayout {
                id: headerRow
                Layout.fillWidth: true
                spacing: 12

                Column {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        visible: overlay.title.length > 0
                        text: overlay.title
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeTitle
                        font.weight: Font.Bold
                    }

                    Text {
                        visible: overlay.subtitle.length > 0
                        text: overlay.subtitle
                        color: theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }
                }

                Item {
                    Layout.alignment: Qt.AlignTop
                    visible: overlay.dismissible
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: closeMouse.containsMouse ? theme.textSecondary : theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.Medium

                        Behavior on color {
                            ColorAnimation {
                                duration: 100
                            }
                        }
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: overlay.close()
                    }
                }
            }

            // Header Divider Line
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: theme.borderSubtle
            }

            // Content Bay
            Item {
                id: contentContainer
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }
    }
}
