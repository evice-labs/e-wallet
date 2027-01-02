import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: toast

    property var bridge: null
    property string message: ""
    property string level: "info" // "success" | "warning" | "error" | "info"
    property bool active: false

    readonly property color accentColor: {
        if (toast.level === "success")
            return theme.statusSuccess;
        if (toast.level === "error")
            return theme.statusDanger;
        if (toast.level === "warning")
            return theme.accentOrange;
        return theme.statusPublic;
    }

    implicitWidth: Math.min(440, Math.max(220, toastRow.implicitWidth + 32))
    implicitHeight: Math.max(40, toastRow.implicitHeight + 20)
    visible: opacity > 0
    opacity: toast.active ? 1.0 : 0.0
    radius: 10
    color: theme.bgSurface
    border.width: 1
    border.color: toast.level === "error" ? Qt.rgba(theme.statusDanger.r, theme.statusDanger.g, theme.statusDanger.b, 0.55) : (toast.level === "warning" ? Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.55) : (toast.level === "success" ? Qt.rgba(theme.statusSuccess.r, theme.statusSuccess.g, theme.statusSuccess.b, 0.45) : theme.borderSubtle))

    Theme {
        id: theme
    }

    Connections {
        target: toast.bridge
        function onToastRequested(message, level) {
            toast.show(message, level);
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutQuad
        }
    }

    Timer {
        id: dismissTimer
        interval: 4000
        repeat: false
        onTriggered: toast.active = false
    }

    function show(msg, lvl) {
        var text = String(msg || "").trim();
        if (!text)
            return;
        var nextLevel = lvl ? String(lvl) : "info";
        if ((nextLevel === "error" || nextLevel === "warning") && toast.bridge && typeof toast.bridge.formatConciseError === "function")
            text = toast.bridge.formatConciseError(text);
        toast.message = text;
        toast.level = nextLevel;
        toast.active = true;
        dismissTimer.restart();
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            dismissTimer.stop();
            toast.active = false;
        }
    }

    RowLayout {
        id: toastRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 8
            Layout.preferredHeight: 8
            Layout.alignment: Qt.AlignVCenter
            radius: 4
            color: toast.accentColor
        }

        Text {
            Layout.fillWidth: true
            text: toast.message
            color: theme.textPrimary
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
            font.weight: Font.Medium
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: "✕"
            color: closeHover.containsMouse ? theme.textPrimary : theme.textSecondary
            font.family: theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium

            MouseArea {
                id: closeHover
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    dismissTimer.stop();
                    toast.active = false;
                }
            }
        }
    }
}
