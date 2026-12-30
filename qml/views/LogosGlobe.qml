import QtQuick

Item {
    id: globe

    property bool activeSpin: false
    property real waveProgress: -1.0
    property var _dots: []

    implicitWidth: 152
    implicitHeight: 152

    function _addUniqueDot(pts, x, y, r) {
        for (let i = 0; i < pts.length; i++) {
            let dx = pts[i].x - x;
            let dy = pts[i].y - y;
            if ((dx * dx + dy * dy) < (0.11 * 0.11))
                return;
        }
        // t: 0.0 at bottom-left corner -> 1.0 at top-right corner
        let t = ((x + y) * 0.5 + 1.0) * 0.5;
        pts.push({
            "x": x,
            "y": y,
            "r": r,
            "t": t
        });
    }

    function _buildFlatGlobeDots() {
        let pts = [];

        // Outer circular ring (28 dots)
        let ringCount = 28;
        for (let i = 0; i < ringCount; i++) {
            let ang = (2.0 * Math.PI * i) / ringCount;
            globe._addUniqueDot(pts, Math.cos(ang), Math.sin(ang), 2.9);
        }

        // Center vertical meridian
        for (let j = -5; j <= 5; j++) {
            globe._addUniqueDot(pts, 0.0, j / 5.0, 2.9);
        }

        // Left & right curved meridians
        for (let k = -4; k <= 4; k++) {
            let my = (k / 5.0);
            let mx = 0.50 * Math.sqrt(Math.max(0.0, 1.0 - my * my));
            globe._addUniqueDot(pts, -mx, my, 2.9);
            globe._addUniqueDot(pts, mx, my, 2.9);
        }

        // Horizontal equator
        for (let e = -5; e <= 5; e++) {
            globe._addUniqueDot(pts, e / 5.0, 0.0, 2.9);
        }

        // Upper & lower curved latitude parallels
        for (let p = -4; p <= 4; p++) {
            let px = p / 5.0;
            let py = 0.42 + 0.16 * (1.0 - px * px);
            if ((px * px + py * py) <= 0.99) {
                globe._addUniqueDot(pts, px, py, 2.9);
                globe._addUniqueDot(pts, px, -py, 2.9);
            }
        }

        return pts;
    }

    function triggerSendSpin() {
        burstWaveAnim.restart();
    }

    onWaveProgressChanged: globeCanvas.requestPaint()
    onWidthChanged: globeCanvas.requestPaint()
    onHeightChanged: globeCanvas.requestPaint()

    Component.onCompleted: {
        globe._dots = globe._buildFlatGlobeDots();
        globeCanvas.requestPaint();
    }

    // One-shot diagonal blink wave (bottom-left -> top-right) when Send is clicked
    NumberAnimation {
        id: burstWaveAnim
        target: globe
        property: "waveProgress"
        from: -0.28
        to: 1.28
        duration: 950
        easing.type: Easing.InOutSine
        onFinished: {
            if (!globe.activeSpin) {
                globe.waveProgress = -1.0;
            }
        }
    }

    // Continuous diagonal blink wave while transfer submission is in flight
    NumberAnimation {
        id: sustainWaveAnim
        target: globe
        property: "waveProgress"
        from: -0.28
        to: 1.28
        duration: 1100
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
        running: globe.activeSpin && !burstWaveAnim.running && globe.visible
        onRunningChanged: {
            if (!running && !burstWaveAnim.running) {
                globe.waveProgress = -1.0;
            }
        }
    }

    Canvas {
        id: globeCanvas
        anchors.fill: parent
        renderTarget: Canvas.Image

        onPaint: {
            let ctx = getContext("2d");
            let w = globeCanvas.width;
            let h = globeCanvas.height;
            ctx.clearRect(0, 0, w, h);

            let dots = globe._dots;
            if (!dots || dots.length === 0)
                return;

            let cx = w * 0.5;
            let cy = h * 0.5;
            let radius = Math.min(w, h) * 0.44;
            let scale = Math.max(0.55, radius / 66.0);
            let wp = globe.waveProgress;
            let waveActive = wp >= -0.28 && wp <= 1.28;
            let band = 0.24;

            for (let i = 0; i < dots.length; i++) {
                let dot = dots[i];
                let alpha = 0.96;
                let rScale = 1.0;
                if (waveActive) {
                    let dist = Math.abs(dot.t - wp);
                    if (dist < band) {
                        let pulse = 0.5 * (1.0 + Math.cos(Math.PI * dist / band));
                        alpha = 0.96 - 0.82 * pulse;
                        rScale = 1.0 - 0.18 * pulse;
                    }
                }
                let sx = cx + dot.x * radius;
                let sy = cy - dot.y * radius;
                ctx.beginPath();
                ctx.arc(sx, sy, dot.r * scale * rScale, 0, Math.PI * 2.0);
                ctx.fillStyle = "rgba(255, 255, 255, " + alpha.toFixed(3) + ")";
                ctx.fill();
            }
        }
    }
}
