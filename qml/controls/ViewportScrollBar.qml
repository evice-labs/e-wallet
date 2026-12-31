import QtQuick
import "../theme"

Rectangle {
    id: scrollTrack

    required property Flickable flickable
    readonly property bool isScrollable: flickable.contentHeight > flickable.height + 2
    readonly property bool isInteracting: scrollTrack.enabled && (flickable.moving || flickable.dragging || trackMouse.containsMouse || trackMouse.pressed || activityTimer.running)
    property real _lastContentY: 0

    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.topMargin: 2
    anchors.bottomMargin: 2
    width: 4
    radius: 2
    color: theme.bgSurfaceSubtle
    visible: isScrollable
    opacity: (isScrollable && isInteracting) ? 1.0 : 0.0
    z: 20

    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Theme {
        id: theme
    }

    Timer {
        id: activityTimer
        interval: 900
        repeat: false
    }

    Connections {
        target: scrollTrack.flickable
        function onContentYChanged() {
            var curY = scrollTrack.flickable.contentY;
            if (scrollTrack.isScrollable && Math.abs(curY - scrollTrack._lastContentY) > 0.5 && curY > 0.5) {
                activityTimer.restart();
            } else if (scrollTrack.isScrollable && scrollTrack._lastContentY > 0.5 && curY <= 0.5) {
                activityTimer.restart();
            }
            scrollTrack._lastContentY = curY;
        }
    }

    Rectangle {
        id: scrollThumb
        width: parent.width
        height: Math.max(30, scrollTrack.flickable.visibleArea.heightRatio * scrollTrack.height)
        y: scrollTrack.flickable.visibleArea.yPosition * scrollTrack.height
        radius: 2
        color: theme.textPrimary
    }

    MouseArea {
        id: trackMouse
        anchors.fill: parent
        hoverEnabled: scrollTrack.enabled
        enabled: scrollTrack.enabled && scrollTrack.isScrollable
        preventStealing: true

        function updateScroll(y) {
            var maxRatio = 1.0 - scrollTrack.flickable.visibleArea.heightRatio;
            if (maxRatio <= 0)
                return;
            var ratio = Math.max(0, Math.min(maxRatio, (y - scrollThumb.height / 2) / scrollTrack.height));
            scrollTrack.flickable.contentY = (ratio / maxRatio) * Math.max(0, scrollTrack.flickable.contentHeight - scrollTrack.flickable.height);
            activityTimer.restart();
        }

        onPositionChanged: mouse => {
            if (pressed)
                updateScroll(mouse.y);
        }

        onPressed: mouse => updateScroll(mouse.y)
    }
}
