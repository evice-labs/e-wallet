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
    property var _nameResolveWaiters: ({})
    property var _namePublishWaiters: ({})

    Component.onCompleted: {
        _attachEventListeners();
    }

    Component.onDestruction: {
        storageBridge._destroyed = true;
        _manifestWaiters = ({});
        _downloadWaiters = ({});
        _uploadWaiters = ({});
        _nameResolveWaiters = ({});
        _namePublishWaiters = ({});
    }

    function _parseJsonPayload(raw) {
        if (raw === null || raw === undefined)
            return null;
        if (typeof raw === "object")
            return raw;
        if (typeof raw === "boolean" || typeof raw === "number")
            return {
                success: !!raw,
                value: raw
            };
        var s = String(raw).trim();
        if (!s)
            return null;
        try {
            return JSON.parse(s);
        } catch (e) {
            return {
                success: false,
                value: s,
                error: s
            };
        }
    }

    function _extractCallOk(parsed) {
        if (parsed === null || parsed === undefined)
            return false;
        if (typeof parsed === "boolean")
            return parsed;
        if (parsed.success !== undefined)
            return !!parsed.success;
        if (parsed.ok !== undefined)
            return !!parsed.ok;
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
        var cb = mapObj[key];
        delete mapObj[key];
        if (!storageBridge._destroyed && cb)
            cb(payloadObj);
    }

    function _attachEventListeners() {
        if (_listenersAttached || typeof logos === "undefined" || !logos)
            return;
        if (typeof logos.on === "function") {
            try {
                logos.on("storage_module", "storageDownloadManifestDone", function (raw) {
                    var data = _parseJsonPayload(raw);
                    if (data && data.cid)
                        _dispatchWaiter(_manifestWaiters, String(data.cid), data);
                });
                logos.on("storage_module", "storageDownloadDone", function (raw) {
                    var data = _parseJsonPayload(raw);
                    if (data && data.sessionId)
                        _dispatchWaiter(_downloadWaiters, String(data.sessionId), data);
                });
                logos.on("storage_module", "storageUploadDone", function (raw) {
                    var data = _parseJsonPayload(raw);
                    if (data && data.sessionId)
                        _dispatchWaiter(_uploadWaiters, String(data.sessionId), data);
                });
                logos.on("storage_module", "storageNameResolveDone", function (raw) {
                    var data = _parseJsonPayload(raw);
                    if (data && data.nameKey)
                        _dispatchWaiter(_nameResolveWaiters, String(data.nameKey), data);
                });
                logos.on("storage_module", "storageNamePublishDone", function (raw) {
                    var data = _parseJsonPayload(raw);
                    if (data && data.label)
                        _dispatchWaiter(_namePublishWaiters, String(data.label), data);
                });
                _listenersAttached = true;
            } catch (e) {
                console.warn("[LogosStorageBridge] Failed attaching logos.on listeners:", e);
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
            if (!parsed || parsed.error) {
                storageBridge.isStorageAvailable = false;
                storageBridge.isStorageRunning = false;
                if (callback)
                    callback(false, parsed ? String(parsed.error) : "storage_module unavailable");
                return;
            }
            var running = !!(parsed.value === true || parsed.success === true);
            storageBridge.isStorageAvailable = true;
            storageBridge.isStorageRunning = running;
            if (callback)
                callback(running, "");
        }, 5000);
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

            _manifestWaiters[cleanCid] = function (manEvent) {
                if (!manEvent || !manEvent.success || !manEvent.manifest) {
                    if (callback)
                        callback({
                            ok: false,
                            status: "fetch_failed",
                            error: (manEvent && manEvent.error) ? String(manEvent.error) : "Failed to fetch storage manifest"
                        });
                    return;
                }

                var dsSize = Number(manEvent.manifest.datasetSize || 0);
                var mime = manEvent.manifest.mimetype ? String(manEvent.manifest.mimetype) : "";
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

                _downloadWaiters[cleanCid] = function (dlEvent) {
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
                };

                _callStorage("downloadToUrl", [cleanCid, cleanPath, false, 65536, useMix, advertise], function (dlCallRes) {
                    if (!dlCallRes || !_extractCallOk(dlCallRes)) {
                        delete _downloadWaiters[cleanCid];
                        if (callback)
                            callback({
                                ok: false,
                                status: "fetch_failed",
                                error: (dlCallRes && dlCallRes.error) ? String(dlCallRes.error) : "Failed dispatching downloadToUrl"
                            });
                    }
                }, 60000);
            };

            _callStorage("downloadManifest", [cleanCid, useMix, advertise], function (manCallRes) {
                if (!manCallRes || !_extractCallOk(manCallRes)) {
                    delete _manifestWaiters[cleanCid];
                    if (callback)
                        callback({
                            ok: false,
                            status: "fetch_failed",
                            error: (manCallRes && manCallRes.error) ? String(manCallRes.error) : "Failed dispatching downloadManifest"
                        });
                }
            }, 30000);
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
            _callStorage("uploadUrl", [cleanPath, 65536, !!advertise], function (res) {
                if (!res || !_extractCallOk(res) || !res.value) {
                    if (callback)
                        callback({
                            ok: false,
                            error: (res && res.error) ? String(res.error) : "Failed starting uploadUrl"
                        });
                    return;
                }
                var sessId = String(res.value);
                _uploadWaiters[sessId] = function (ev) {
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
                };
            }, 60000);
        });
    }

    function resolveName(nameKey, callback) {
        var cleanKey = String(nameKey || "").trim();
        if (!cleanKey) {
            if (callback)
                callback({
                    ok: false,
                    error: "Name key is required"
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
            _nameResolveWaiters[cleanKey] = function (ev) {
                if (!ev || !ev.success) {
                    if (callback)
                        callback({
                            ok: false,
                            error: (ev && ev.error) ? String(ev.error) : "Storage name resolution failed"
                        });
                    return;
                }
                if (callback)
                    callback({
                        ok: true,
                        nameKey: cleanKey,
                        cid: ev.cid ? String(ev.cid) : ""
                    });
            };
            _callStorage("nameResolve", [cleanKey], function (res) {
                if (!res || !_extractCallOk(res)) {
                    delete _nameResolveWaiters[cleanKey];
                    if (callback)
                        callback({
                            ok: false,
                            error: (res && res.error) ? String(res.error) : "Failed dispatching nameResolve"
                        });
                }
            }, 30000);
        });
    }

    function publishName(label, cid, callback) {
        var cleanLabel = String(label || "").trim();
        var cleanCid = String(cid || "").trim();
        if (!cleanLabel || !cleanCid) {
            if (callback)
                callback({
                    ok: false,
                    error: "Label and CID are required"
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
            _namePublishWaiters[cleanLabel] = function (ev) {
                if (!ev || !ev.success) {
                    if (callback)
                        callback({
                            ok: false,
                            error: (ev && ev.error) ? String(ev.error) : "Storage name publish failed"
                        });
                    return;
                }
                if (callback)
                    callback({
                        ok: true,
                        label: cleanLabel,
                        cid: cleanCid,
                        nameKey: ev.nameKey ? String(ev.nameKey) : ""
                    });
            };
            _callStorage("namePublish", [cleanLabel, cleanCid, 0], function (res) {
                if (!res || !_extractCallOk(res)) {
                    delete _namePublishWaiters[cleanLabel];
                    if (callback)
                        callback({
                            ok: false,
                            error: (res && res.error) ? String(res.error) : "Failed dispatching namePublish"
                        });
                }
            }, 30000);
        });
    }
}
