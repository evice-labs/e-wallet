import QtQuick

Item {
    id: root

    property var preview: null
    property bool coverMode: false

    property int imgWidth: 0
    property int imgHeight: 0
    property var cachedBytes: null

    readonly property bool hasImage: imgWidth > 0 && imgHeight > 0 && cachedBytes !== null && cachedBytes.length >= imgWidth * imgHeight * 4
    readonly property real naturalAspectRatio: (imgWidth > 0 && imgHeight > 0) ? (imgWidth / imgHeight) : 1.0

    readonly property var _b64Lookup: {
        var chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        var lut = new Array(128);
        for (var k = 0; k < 128; k++)
            lut[k] = -1;
        for (var i = 0; i < chars.length; i++)
            lut[chars.charCodeAt(i)] = i;
        return lut;
    }

    function _decodeBase64(b64) {
        var s = String(b64 || "").replace(/[^A-Za-z0-9+/=]/g, "");
        var len = s.length;
        if (len === 0 || (len % 4) !== 0)
            return null;
        var pad = 0;
        if (len >= 2) {
            if (s.charAt(len - 1) === "=")
                pad++;
            if (s.charAt(len - 2) === "=")
                pad++;
        }
        var outLen = (len / 4) * 3 - pad;
        if (outLen <= 0)
            return null;
        var lut = root._b64Lookup;
        var bytes = new Uint8Array(outLen);
        var o = 0;
        for (var i = 0; i < len; i += 4) {
            var code0 = s.charCodeAt(i);
            var code1 = s.charCodeAt(i + 1);
            var code2 = s.charCodeAt(i + 2);
            var code3 = s.charCodeAt(i + 3);
            var c0 = code0 < 128 ? lut[code0] : -1;
            var c1 = code1 < 128 ? lut[code1] : -1;
            var c2 = code2 === 61 ? 0 : (code2 < 128 ? lut[code2] : -1);
            var c3 = code3 === 61 ? 0 : (code3 < 128 ? lut[code3] : -1);
            if (c0 < 0 || c1 < 0 || c2 < 0 || c3 < 0)
                return null;
            var triple = (c0 << 18) | (c1 << 12) | (c2 << 6) | c3;
            if (o < outLen)
                bytes[o++] = (triple >> 16) & 255;
            if (o < outLen)
                bytes[o++] = (triple >> 8) & 255;
            if (o < outLen)
                bytes[o++] = triple & 255;
        }
        return bytes;
    }

    function _syncPreview() {
        var p = root.preview;
        if (!p || !p.rgba_base64) {
            root.imgWidth = 0;
            root.imgHeight = 0;
            root.cachedBytes = null;
            return;
        }
        var w = Math.floor(Number(p.width || 0));
        var h = Math.floor(Number(p.height || 0));
        var decoded = (w > 0 && h > 0) ? root._decodeBase64(p.rgba_base64) : null;
        if (!decoded || decoded.length < w * h * 4) {
            root.imgWidth = 0;
            root.imgHeight = 0;
            root.cachedBytes = null;
            return;
        }
        root.imgWidth = w;
        root.imgHeight = h;
        root.cachedBytes = decoded;
        canvas.requestPaint();
    }

    function repaint() {
        if (root.hasImage && canvas.available)
            canvas.requestPaint();
    }

    onPreviewChanged: _syncPreview()
    onCoverModeChanged: repaint()
    onVisibleChanged: {
        if (visible && root.hasImage)
            canvas.requestPaint();
    }
    Component.onCompleted: _syncPreview()

    Canvas {
        id: canvas
        anchors.fill: parent
        visible: root.hasImage

        onAvailableChanged: {
            if (available && root.hasImage)
                requestPaint();
        }
        onVisibleChanged: {
            if (visible && available && root.hasImage)
                requestPaint();
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            if (!root.hasImage || width <= 0 || height <= 0)
                return;
            var w = root.imgWidth;
            var h = root.imgHeight;
            var bytes = root.cachedBytes;
            var scale = root.coverMode ? Math.max(width / w, height / h) : Math.min(width / w, height / h);
            var drawW = w * scale;
            var drawH = h * scale;
            var left = (width - drawW) / 2;
            var top = (height - drawH) / 2;
            try {
                var img = ctx.createImageData(w, h);
                var d = img.data;
                var total = w * h * 4;
                if (typeof d.set === "function") {
                    d.set(bytes.length === total ? bytes : bytes.subarray(0, total));
                } else {
                    for (var i = 0; i < total; i++)
                        d[i] = bytes[i];
                }
                ctx.drawImage(img, left, top, drawW, drawH);
                return;
            } catch (eFast) {
                ctx.reset();
            }
            for (var y = 0; y < h; y++) {
                var y0 = Math.round(top + y * scale);
                var y1 = Math.round(top + (y + 1) * scale);
                var x = 0;
                while (x < w) {
                    var at = (y * w + x) * 4;
                    var run = x + 1;
                    while (run < w && bytes[at] === bytes[(y * w + run) * 4] && bytes[at + 1] === bytes[(y * w + run) * 4 + 1] && bytes[at + 2] === bytes[(y * w + run) * 4 + 2] && bytes[at + 3] === bytes[(y * w + run) * 4 + 3]) {
                        run++;
                    }
                    if (bytes[at + 3] > 0) {
                        ctx.fillStyle = "rgba(" + bytes[at] + "," + bytes[at + 1] + "," + bytes[at + 2] + "," + (bytes[at + 3] / 255) + ")";
                        var x0 = Math.round(left + x * scale);
                        var x1 = Math.round(left + run * scale);
                        ctx.fillRect(x0, y0, Math.max(1, x1 - x0), Math.max(1, y1 - y0));
                    }
                    x = run;
                }
            }
        }
    }
}
