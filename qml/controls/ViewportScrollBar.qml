import QtQuick
import "../theme"

Rectangle {
    id: scrollTrack

    required property Flickable flickable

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

    Theme {
        id: theme
    }

    Rectangle {
        id: scrollThumb
        width: parent.width
        height: Math.max(30, scrollTrack.flickable.visibleArea.heightRatio * scrollTrack.height)
        y: scrollTrack.flickable.visibleArea.yPosition * scrollTrack.height
        radius: 2
        color: theme.borderActive
    }

    MouseArea {
        anchors.fill: parent
        preventStealing: true

        function updateScroll(y) {
            var maxRatio = 1.0 - scrollTrack.flickable.visibleArea.heightRatio;
            if (maxRatio <= 0)
                return;
            var ratio = Math.max(0, Math.min(maxRatio, (y - scrollThumb.height / 2) / scrollTrack.height));
            scrollTrack.flickable.contentY = (ratio / maxRatio) * Math.max(0, scrollTrack.flickable.contentHeight - scrollTrack.flickable.height);
        }

        onPositionChanged: mouse => {
            if (pressed)
                updateScroll(mouse.y);
        }

        onPressed: mouse => updateScroll(mouse.y)
    }
}
