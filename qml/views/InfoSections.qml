import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: root

    property var info: null

    clip: true
    onInfoChanged: flickable.contentY = 0

    Theme {
        id: theme
    }

    component Section: ColumnLayout {
        id: sec

        property string heading: ""
        property string text: ""

        Layout.fillWidth: true
        spacing: theme.spacingTiny
        visible: sec.text.length > 0

        Text {
            text: sec.heading
            color: theme.textMuted
            font.family: theme.fontMono
            font.pixelSize: theme.fontSizeTiny
            font.weight: Font.Bold
        }

        Text {
            Layout.fillWidth: true
            text: sec.text
            color: theme.textSecondary
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }
    }

    Flickable {
        id: flickable

        anchors.fill: parent
        anchors.rightMargin: scrollTrack.visible ? 10 : 0
        contentWidth: width
        contentHeight: sections.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        Behavior on contentY {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutQuad
            }
        }

        ColumnLayout {
            id: sections

            width: flickable.width
            spacing: theme.spacingMedium

            Section {
                heading: qsTr("WHAT IS IT")
                text: (root.info && root.info.what) ? root.info.what : ""
            }

            Section {
                heading: qsTr("HOW IT WORKS")
                text: (root.info && root.info.howItWorks) ? root.info.howItWorks : ((root.info && root.info.calc) ? root.info.calc : "")
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: theme.spacingSmall
                visible: !!(root.info && root.info.states && root.info.states.length > 0)

                Text {
                    text: qsTr("STATES")
                    color: theme.textMuted
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }

                Repeater {
                    model: (root.info && root.info.states) ? root.info.states : []

                    RowLayout {
                        id: stateRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: theme.spacingSmall

                        Text {
                            Layout.preferredWidth: 132
                            Layout.alignment: Qt.AlignTop
                            text: stateRow.modelData.label
                            color: theme.textPrimary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: stateRow.modelData.meaning
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }

    // STATIC VIEWPORT SCROLLBAR TRACK & THUMB
    Rectangle {
        id: scrollTrack

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        width: 4
        radius: 2
        color: theme.bgSurfaceSubtle
        visible: flickable.visibleArea.heightRatio < 1.0
        z: 20

        Rectangle {
            id: scrollThumb

            width: parent.width
            height: Math.max(30, flickable.visibleArea.heightRatio * scrollTrack.height)
            y: flickable.visibleArea.yPosition * scrollTrack.height
            radius: 2
            color: theme.textPrimary
        }

        MouseArea {
            anchors.fill: parent
            preventStealing: true

            function scrollToY(yPos) {
                var maxRatio = 1.0 - flickable.visibleArea.heightRatio;
                if (maxRatio <= 0 || scrollTrack.height <= 0)
                    return;
                var ratio = Math.max(0, Math.min(maxRatio, (yPos - scrollThumb.height / 2) / scrollTrack.height));
                var maxScroll = Math.max(0, flickable.contentHeight - flickable.height);
                flickable.contentY = (ratio / maxRatio) * maxScroll;
            }

            onPositionChanged: mouse => {
                if (pressed)
                    scrollToY(mouse.y);
            }
            onPressed: mouse => scrollToY(mouse.y)
        }
    }
}
