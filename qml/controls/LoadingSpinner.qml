import QtQuick
import "../theme"

Item {
    id: root

    property int size: 28
    property int lineWidth: 3
    property bool running: true
    property color spinnerColor: theme.textPrimary
    property color trackColor: Qt.rgba(1.0, 1.0, 1.0, 0.16)

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Theme {
        id: theme
    }

    onSpinnerColorChanged: arcCanvas.requestPaint()
    onTrackColorChanged: arcCanvas.requestPaint()
    onLineWidthChanged: arcCanvas.requestPaint()
    onSizeChanged: arcCanvas.requestPaint()

    Canvas {
        id: arcCanvas
        anchors.fill: parent
        Component.onCompleted: requestPaint()

        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var cx = width / 2;
            var cy = height / 2;
            var r = Math.max(2, Math.min(cx, cy) - root.lineWidth / 2 - 1);

            ctx.lineWidth = root.lineWidth;
            ctx.lineCap = "round";

            // Subtle background track ring
            ctx.strokeStyle = root.trackColor;
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2, false);
            ctx.stroke();

            // Animated 270-degree foreground arc
            ctx.strokeStyle = root.spinnerColor;
            ctx.beginPath();
            ctx.arc(cx, cy, r, -Math.PI / 2, Math.PI, false);
            ctx.stroke();
        }

        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 850
            loops: Animation.Infinite
            running: root.running && root.visible
        }
    }
}
