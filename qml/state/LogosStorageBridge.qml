import QtQuick

Item {
    id: storageBridge

    readonly property bool isHostAvailable: typeof logos !== "undefined" && (typeof logos.callModuleAsync === "function" || typeof logos.callModule === "function")
    readonly property bool isAsyncHostAvailable: typeof logos !== "undefined" && typeof logos.callModuleAsync === "function"

    property bool isStorageAvailable: false
    property bool isStorageRunning: false
    property bool _destroyed: false
    property bool _listenersAttached: false

    property var _manifestWaiters: ({})
    property var _downloadWaiters: ({})
    property var _uploadWaiters: ({})
    property var _armWaiters: []
    property int _armRetries: 0
    property int _waiterTimeoutMs: 45000

    Component.onCompleted: {
        _attachEventListeners();
    }

    Component.onDestruction: {
        storageBridge._destroyed = true;
        waiterSweepTimer.stop();
        armWaitTimer.stop();
        _armWaiters = [];
        _manifestWaiters = ({});
        _downloadWaiters = ({});
        _uploadWaiters = ({});
    }

    Connections {
        target: typeof logos !== "undefined" ? logos : null
        ignoreUnknownSignals: true

        function onModuleEventReceived(moduleName, eventName, data) {
            if (storageBridge._destroyed || moduleName !== "storage_module")
                return;
            var rawItem = (data !== null && data !== undefined && typeof data === "object" && data.length !== undefined && data.length > 0) ? data[0] : data;
            var payload = storageBridge._parseJsonPayload(rawItem);
            if (!payload || typeof payload !== "object")
                return;
            if (eventName === "storageDownloadManifestDone" && payload.cid)
                storageBridge._dispatchWaiter(storageBridge._manifestWaiters, String(payload.cid), payload);
            else if (eventName === "storageDownloadDone" && payload.sessionId)
                storageBridge._dispatchWaiter(storageBridge._downloadWaiters, String(payload.sessionId), payload);
            else if (eventName === "storageUploadDone" && payload.sessionId)
                storageBridge._dispatchWaiter(storageBridge._uploadWaiters, String(payload.sessionId), payload);
        }
    }

    Timer {
        id: armWaitTimer
        interval: 100
        repeat: false
        onTriggered: storageBridge._flushArmWaiters()
    }

    Timer {
        id: waiterSweepTimer
        interval: 5000
        repeat: true
        running: false
        onTriggered: storageBridge._sweepExpiredWaiters()
    }

    function _hasPendingStorageSubs() {
        if (typeof logos === "undefined" || !logos || typeof logos.pendingEventSubscriptions !== "function")
            return false;
        var pending = logos.pendingEventSubscriptions();
        if (!pending || pending.length === undefined)
            return false;
        for (var i = 0; i < pending.length; i++) {
            if (String(pending[i]).indexOf("storage_module::") === 0)
                return true;
        }
        return false;
    }

    function _flushArmWaiters() {
        if (storageBridge._destroyed)
            return;
        if (_hasPendingStorageSubs() && _armRetries < 25) {
            _armRetries++;
            armWaitTimer.restart();
            return;
        }
        _armRetries = 0;
        var waiters = _armWaiters.slice();
        _armWaiters = [];
        for (var i = 0; i < waiters.length; i++) {
            if (waiters[i])
                waiters[i]();
        }
    }

    function _whenEventsArmed(callback) {
        _attachEventListeners();
        if (!_hasPendingStorageSubs()) {
            callback();
            return;
        }
        _armWaiters.push(callback);
        if (!armWaitTimer.running) {
            _armRetries = 0;
            armWaitTimer.start();
        }
    }

    function _registerWaiter(mapObj, key, fn) {
        if (!key || !mapObj)
            return;
        mapObj[key] = {
            cb: fn,
            ts: Date.now()
        };
        if (!waiterSweepTimer.running)
            waiterSweepTimer.start();
    }

    function _hasPendingWaiters() {
        var maps = [_manifestWaiters, _downloadWaiters, _uploadWaiters];
        for (var i = 0; i < maps.length; i++) {
            if (Object.keys(maps[i]).length > 0)
                return true;
        }
        return false;
    }

    function _sweepExpiredWaiters() {
        var now = Date.now();
        var maps = [_manifestWaiters, _downloadWaiters, _uploadWaiters];
        for (var i = 0; i < maps.length; i++) {
            var m = maps[i];
            var keys = Object.keys(m);
            for (var j = 0; j < keys.length; j++) {
                var k = keys[j];
                var entry = m[k];
                if (entry && (now - entry.ts) >= storageBridge._waiterTimeoutMs) {
                    delete m[k];
                    console.warn("[LogosStorageBridge] Timed out waiting for storage_module event key:", k);
                    if (!storageBridge._destroyed && entry.cb) {
                        entry.cb({
                            success: false,
                            error: "Timed out waiting for Logos Storage event"
                        });
                    }
                }
            }
        }
        if (!_hasPendingWaiters())
            waiterSweepTimer.stop();
    }

    function _parseJsonPayload(raw) {
        if (raw === null || raw === undefined)
            return null;
        var parsed = raw;
        if (typeof raw === "string") {
            var s = raw.trim();
            if (!s)
                return null;
            try {
                parsed = JSON.parse(s);
            } catch (e) {
                return {
                    success: false,
                    value: s,
                    error: s
                };
            }
        }
        if (parsed && typeof parsed === "object" && !Array.isArray(parsed) && parsed.result !== undefined && parsed.success === undefined && parsed.ok === undefined && parsed.error === undefined) {
            return _parseJsonPayload(parsed.result);
        }
        return parsed;
    }

    function _extractCallOk(parsed) {
        if (parsed === null || parsed === undefined)
            return false;
        if (typeof parsed === "boolean")
            return parsed;
        if (typeof parsed === "object") {
            if (parsed.error && parsed.success !== true && parsed.ok !== true)
                return false;
            if (parsed.success !== undefined)
                return !!parsed.success;
            if (parsed.ok !== undefined)
                return !!parsed.ok;
        }
        return false;
    }

    function _callStorage(method, args, callback, timeoutMs) {
        if (!isHostAvailable) {
            if (callback)
                callback({
                    success: false,
                    error: "Logos module host unavailable"
                });
            return;
        }
        var safeArgs = args || [];
        try {
            if (isAsyncHostAvailable) {
                logos.callModuleAsync("storage_module", method, safeArgs, function (rawResult) {
                    if (storageBridge._destroyed)
                        return;
                    if (callback)
                        callback(_parseJsonPayload(rawResult));
                }, timeoutMs || 30000);
            } else {
                var syncRaw = logos.callModule("storage_module", method, safeArgs);
                if (!storageBridge._destroyed && callback)
                    callback(_parseJsonPayload(syncRaw));
            }
        } catch (err) {
            console.warn("[LogosStorageBridge] callStorage failed:", method, err);
            if (!storageBridge._destroyed && callback)
                callback({
                    success: false,
                    error: String(err)
                });
        }
    }

    function _dispatchWaiter(mapObj, key, payloadObj) {
        if (!key || !mapObj || !mapObj[key])
            return;
        var entry = mapObj[key];
        delete mapObj[key];
        if (!_hasPendingWaiters())
            waiterSweepTimer.stop();
        if (!storageBridge._destroyed && entry && entry.cb)
            entry.cb(payloadObj);
    }

    function _attachEventListeners() {
        if (_listenersAttached || typeof logos === "undefined" || !logos)
            return;
        if (typeof logos.onModuleEvent === "function") {
            try {
                var events = ["storageDownloadManifestDone", "storageDownloadDone", "storageUploadDone"];
                var okAll = true;
                for (var i = 0; i < events.length; i++) {
                    if (!logos.onModuleEvent("storage_module", events[i]))
                        okAll = false;
                }
                _listenersAttached = okAll;
            } catch (e) {
                console.warn("[LogosStorageBridge] Failed subscribing via logos.onModuleEvent:", e);
            }
        }
    }

    function checkRunning(callback) {
        if (!isHostAvailable) {
            storageBridge.isStorageAvailable = false;
            storageBridge.isStorageRunning = false;
            if (callback)
                callback(false, "Host unavailable");
            return;
        }
        _attachEventListeners();
        _callStorage("isRunning", [], function (parsed) {
            if (parsed === null || parsed === undefined || (typeof parsed === "object" && parsed.error)) {
                storageBridge.isStorageAvailable = false;
                storageBridge.isStorageRunning = false;
                if (callback)
                    callback(false, (parsed && parsed.error) ? String(parsed.error) : "storage_module unavailable");
                return;
            }
            var running = (parsed === true) || (typeof parsed === "object" && (parsed.value === true || parsed.success === true));
            storageBridge.isStorageAvailable = true;
            storageBridge.isStorageRunning = running;
            if (callback)
                callback(running, running ? "" : "Logos Storage node is not running");
        }, 5000);
    }

    function _findLocalManifest(cleanCid, callback) {
        _callStorage("manifests", [], function (parsed) {
            if (!parsed || !_extractCallOk(parsed)) {
                callback(null);
                return;
            }
            var list = parsed.value;
            if (typeof list === "string") {
                try {
                    list = JSON.parse(list);
                } catch (e) {
                    list = null;
                }
            }
            if (!Array.isArray(list)) {
                callback(null);
                return;
            }
            for (var i = 0; i < list.length; i++) {
                var item = list[i];
                if (item && String(item.cid || "").trim() === cleanCid) {
                    callback(item);
                    return;
                }
            }
            callback(null);
        }, 10000);
    }

    function _startDownloadToUrl(cleanCid, cleanPath, manifestObj, maxBytes, useMix, advertise, callback) {
        var dsSize = Number((manifestObj && manifestObj.datasetSize) || 0);
        var mime = (manifestObj && manifestObj.mimetype) ? String(manifestObj.mimetype) : "";
        if (maxBytes > 0 && dsSize > maxBytes) {
            if (callback)
                callback({
                    ok: false,
                    status: "payload_too_large",
                    size_bytes: dsSize,
                    limit_bytes: maxBytes,
                    error: "Dataset exceeds documented " + maxBytes + "-byte limit (" + dsSize + " bytes)"
                });
            return;
        }

        _registerWaiter(_downloadWaiters, cleanCid, function (dlEvent) {
            if (!dlEvent || !dlEvent.success) {
                if (callback)
                    callback({
                        ok: false,
                        status: "fetch_failed",
                        error: (dlEvent && dlEvent.error) ? String(dlEvent.error) : "Logos Storage download failed"
                    });
                return;
            }
            if (callback)
                callback({
                    ok: true,
                    cid: cleanCid,
                    path: cleanPath,
                    mime_type: mime,
                    size_bytes: dsSize
                });
        });

        _callStorage("downloadToUrl", [cleanCid, cleanPath, false, 65536, useMix, advertise], function (dlCallRes) {
            if (!dlCallRes || !_extractCallOk(dlCallRes)) {
                delete _downloadWaiters[cleanCid];
                if (!_hasPendingWaiters())
                    waiterSweepTimer.stop();
                if (callback)
                    callback({
                        ok: false,
                        status: "fetch_failed",
                        error: (dlCallRes && dlCallRes.error) ? String(dlCallRes.error) : "Failed dispatching downloadToUrl"
                    });
            }
        }, 60000);
    }

    function downloadCidToPath(cid, targetPath, maxBytes, isPrivateAccount, callback) {
        var cleanCid = String(cid || "").trim();
        var cleanPath = String(targetPath || "").trim();
        if (!cleanCid || !cleanPath) {
            if (callback)
                callback({
                    ok: false,
                    status: "invalid_metadata",
                    error: "CID and staging path are required"
                });
            return;
        }

        checkRunning(function (running, errMsg) {
            if (!running) {
                if (callback)
                    callback({
                        ok: false,
                        status: "requires_storage_module",
                        error: errMsg || "Logos Storage module is not running"
                    });
                return;
            }

            var useMix = !!isPrivateAccount;
            var advertise = !useMix;

            _whenEventsArmed(function () {
                // Fast-path: skip DHT manifest lookup if the CID is already stored locally.
                _findLocalManifest(cleanCid, function (localManifest) {
                    if (localManifest) {
                        _startDownloadToUrl(cleanCid, cleanPath, localManifest, maxBytes, useMix, advertise, callback);
                        return;
                    }

                    _registerWaiter(_manifestWaiters, cleanCid, function (manEvent) {
                        if (!manEvent || !manEvent.success || !manEvent.manifest) {
                            if (callback)
                                callback({
                                    ok: false,
                                    status: "fetch_failed",
                                    error: (manEvent && manEvent.error) ? String(manEvent.error) : "Failed to fetch storage manifest"
                                });
                            return;
                        }
                        _startDownloadToUrl(cleanCid, cleanPath, manEvent.manifest, maxBytes, useMix, advertise, callback);
                    });

                    _callStorage("downloadManifest", [cleanCid, useMix, advertise], function (manCallRes) {
                        if (!manCallRes || !_extractCallOk(manCallRes)) {
                            delete _manifestWaiters[cleanCid];
                            if (!_hasPendingWaiters())
                                waiterSweepTimer.stop();
                            console.warn("[LogosStorageBridge] downloadManifest failed:", cleanCid, manCallRes ? manCallRes.error : "");
                            if (callback)
                                callback({
                                    ok: false,
                                    status: "fetch_failed",
                                    error: (manCallRes && manCallRes.error) ? String(manCallRes.error) : "Failed dispatching downloadManifest"
                                });
                        }
                    }, 30000);
                });
            });
        });
    }

    function uploadFile(filePath, advertise, callback) {
        var cleanPath = String(filePath || "").trim();
        if (!cleanPath) {
            if (callback)
                callback({
                    ok: false,
                    error: "File path is required"
                });
            return;
        }
        checkRunning(function (running, errMsg) {
            if (!running) {
                if (callback)
                    callback({
                        ok: false,
                        error: errMsg || "Logos Storage module is not running"
                    });
                return;
            }
            _whenEventsArmed(function () {
                _callStorage("uploadUrl", [cleanPath, 65536, !!advertise], function (res) {
                    if (!res || !_extractCallOk(res) || !res.value) {
                        console.warn("[LogosStorageBridge] uploadUrl failed:", res ? res.error : "");
                        if (callback)
                            callback({
                                ok: false,
                                error: (res && res.error) ? String(res.error) : "Failed starting uploadUrl"
                            });
                        return;
                    }
                    var sessId = String(res.value);
                    _registerWaiter(_uploadWaiters, sessId, function (ev) {
                        if (!ev || !ev.success || !ev.cid) {
                            if (callback)
                                callback({
                                    ok: false,
                                    error: (ev && ev.error) ? String(ev.error) : "Logos Storage upload failed"
                                });
                            return;
                        }
                        if (callback)
                            callback({
                                ok: true,
                                cid: String(ev.cid),
                                uri: "logos://" + String(ev.cid)
                            });
                    });
                }, 60000);
            });
        });
    }
}
