import QtQuick
import QtCore

Item {
    id: bridge

    Settings {
        id: bridgeCache
        category: "LogosEWalletBridgeState"
        property bool hadWallet: false
    }

    readonly property bool isAsyncHostAvailable: typeof logos !== "undefined" && typeof logos.callModuleAsync === "function"
    readonly property bool isHostAvailable: typeof logos !== "undefined" && (typeof logos.callModuleAsync === "function" || typeof logos.callModule === "function")
    property bool isInitialized: bridgeCache.hadWallet
    property bool isLocked: true
    property bool hasSeedVault: false
    property bool seedBackedUp: false
    readonly property bool needsSeedBackupNotice: isInitialized && !isLocked && hasSeedVault && !seedBackedUp
    property bool _destroyed: false

    // Ephemeral internal session handle; invalidated on backend restart or lock
    property string activeSessionId: ""

    property string currentNetwork: "Logos Testnet 0.4"
    property string activeAccountAddress: ""
    property string dataDir: {
        var urlStr = StandardPaths.writableLocation(StandardPaths.GenericDataLocation).toString();
        if (urlStr.startsWith("file://")) {
            urlStr = urlStr.substring(7);
        }
        return urlStr ? (urlStr + "/Logos/module_data/e_wallet_core") : "";
    }

    signal errorOccurred(string method, string message)
    signal walletStateChanged
    signal toastRequested(string message, string level)

    function formatConciseError(reason) {
        var msg = String(reason || "Execution failed").trim();
        msg = msg.replace(/\b(SequencerClientError|InvalidArgument|Internal|NameResolutionError|WalletError)\("((?:\\.|[^"\\])*)"\)/g, function (_, _variant, inner) {
            return inner.replace(/\\"/g, "\"").replace(/\\\\/g, "\\");
        });
        msg = msg.replace(/\b(SequencerClientError|InvalidArgument|Internal|NameResolutionError|WalletError)\(([^)]*)\)/g, "$2");
        msg = msg.replace(/^"|"$/g, "").replace(/(?:Refused against the head state|Refused by the mempool|Program violated execution rules|Invalid native transfer|Invalid input|Invalid argument):\s*/gi, "").replace(/\b([1-9A-HJ-NP-Za-km-z]{32,})\b/g, function (id) {
            return id.substring(0, 6) + "..." + id.substring(id.length - 4);
        }).replace(/\s+/g, " ").trim();
        return msg.length > 0 ? msg : "Execution failed";
    }

    Component.onCompleted: {
        checkStatus();
    }

    Component.onDestruction: {
        bridge._destroyed = true;
    }

    function checkStatus() {
        if (!isHostAvailable) {
            console.warn("[WalletBridge] logos.callModule host is not available in standalone execution.");
            bridge.isInitialized = false;
            bridge.isLocked = true;
            bridge.walletStateChanged();
            return;
        }

        invoke("isInitialized", [], function (res) {
            var alreadyInitialized = false;
            if (res) {
                if (res.value === true || res.initialized === true) {
                    alreadyInitialized = true;
                }
            }

            if (alreadyInitialized) {
                fetchSdkInfoAndSession();
            } else {
                // Query Core Module & SDK for keystore persistence status
                invoke("hasWallet", [bridge.dataDir], function (hasRes) {
                    var walletExists = false;
                    if (hasRes) {
                        if (hasRes.exists !== undefined) {
                            walletExists = !!hasRes.exists;
                        } else if (hasRes.value !== undefined) {
                            walletExists = !!hasRes.value;
                        }
                    }

                    if (!walletExists) {
                        console.log("[WalletBridge] Core Module reports no existing keystore. Presenting onboarding screen.");
                        bridge.isInitialized = false;
                        bridgeCache.hadWallet = false;
                        bridge.isLocked = true;
                        bridge.walletStateChanged();
                        return;
                    }

                    // Persistent encrypted storage exists on disk: probe engine instance with persistent storage directory
                    invoke("initEngine", [bridge.dataDir, ""], function (initRes) {
                        if (initRes && initRes.ok) {
                            fetchSdkInfoAndSession();
                        } else {
                            // If initEngine fails with path initialization error, it means an encrypted keystore
                            // already exists on disk (wallet_storage.json) and requires the master password.
                            var errMsg = (initRes && initRes.error) ? String(initRes.error) : "";
                            var isLockedKeystore = errMsg.indexOf("Failed to initialize wallet engine at path") !== -1 || errMsg.indexOf("InvalidPassword") !== -1 || errMsg.indexOf("WALLET_LOCKED") !== -1;

                            if (isLockedKeystore) {
                                console.log("[WalletBridge] Persistent encrypted wallet detected on disk. Presenting lock screen.");
                                bridge.isInitialized = true;
                                bridgeCache.hadWallet = true;
                                bridge.isLocked = true;
                                bridge.walletStateChanged();
                            } else {
                                console.error("[WalletBridge] initEngine failed:", JSON.stringify(initRes));
                                bridge.isInitialized = false;
                                bridgeCache.hadWallet = false;
                                bridge.isLocked = true;
                                bridge.walletStateChanged();
                            }
                        }
                    });
                });
            }
        });
    }

    function _applySdkInfo(res) {
        var isInit = (res.wallet_initialized !== undefined) ? !!res.wallet_initialized : (res.initialized !== undefined ? !!res.initialized : false);
        var isLock = (res.wallet_locked !== undefined) ? !!res.wallet_locked : (res.locked !== undefined ? !!res.locked : true);
        bridge.isInitialized = isInit;
        bridgeCache.hadWallet = isInit;
        bridge.isLocked = isLock;
        bridge.hasSeedVault = !!res.has_seed_vault;
        bridge.seedBackedUp = !!res.seed_backed_up;
        if (res.network) {
            bridge.currentNetwork = res.network;
        }
    }

    function refreshSdkInfo(callback) {
        _callRaw("getSdkInfo", [], function (rawRes) {
            var res = parseJsonResult(rawRes);
            if (res && res.ok) {
                _applySdkInfo(res);
                bridge.walletStateChanged();
            }
            if (callback)
                callback(res);
        });
    }

    function fetchSdkInfoAndSession() {
        invoke("getSdkInfo", [], function (res) {
            if (res && res.ok) {
                _applySdkInfo(res);
                if (bridge.isInitialized && !bridge.isLocked) {
                    ensureActiveSession(function () {
                        bridge.walletStateChanged();
                    });
                } else {
                    bridge.walletStateChanged();
                }
            } else {
                bridge.isInitialized = false;
                bridgeCache.hadWallet = false;
                bridge.isLocked = true;
                bridge.hasSeedVault = false;
                bridge.seedBackedUp = false;
                bridge.walletStateChanged();
            }
        });
    }

    function ensureActiveSession(callback) {
        if (bridge.activeSessionId && bridge.activeSessionId.length > 0) {
            if (callback)
                callback({
                    ok: true,
                    session_id: bridge.activeSessionId
                });
            return;
        }

        invoke("connectDApp", ["internal_wallet_ui", 1], function (res) {
            if (res && res.ok && res.session_id) {
                bridge.activeSessionId = res.session_id;
                console.log("[WalletBridge] Internal dApp session active:", bridge.activeSessionId);
            } else {
                var errStr = (res && res.error) ? String(res.error) : "";
                if (errStr.indexOf("WalletLocked") !== -1 || errStr.indexOf("locked") !== -1) {
                    bridge.isLocked = true;
                    bridge.activeSessionId = "";
                    bridge.walletStateChanged();
                }
                console.warn("[WalletBridge] connectDApp failed:", JSON.stringify(res));
            }
            if (callback)
                callback(res);
        });
    }

    function parseJsonResult(rawResult) {
        var parsed = rawResult;
        for (var unwrapCount = 0; unwrapCount < 3 && typeof parsed === "string"; unwrapCount++) {
            var trimmed = parsed.trim();
            if ((trimmed.startsWith("{") && trimmed.endsWith("}")) || (trimmed.startsWith("[") && trimmed.endsWith("]")) || (trimmed.startsWith("\"") && trimmed.endsWith("\""))) {
                try {
                    parsed = JSON.parse(trimmed);
                } catch (e) {
                    break;
                }
            } else {
                break;
            }
        }

        if (typeof parsed !== "object" || parsed === null) {
            parsed = {
                ok: true,
                value: parsed
            };
        }
        return parsed;
    }

    function _callRaw(method, args, onDone, timeoutMs) {
        var safeArgs = args || [];
        if (isAsyncHostAvailable) {
            logos.callModuleAsync("e_wallet_core", method, safeArgs, function (rawResult) {
                if (bridge._destroyed)
                    return;
                if (onDone)
                    onDone(rawResult);
            }, timeoutMs || 30000);
            return;
        }
        var syncResult = logos.callModule("e_wallet_core", method, safeArgs);
        if (!bridge._destroyed && onDone)
            onDone(syncResult);
    }

    function _finalizeInvoke(method, args, parsed, callback) {
        if (bridge._destroyed)
            return;
        if (parsed && parsed.ok === false) {
            bridge.errorOccurred(method, parsed.error || "Unknown engine error");
        } else if (parsed && parsed.ok === true) {
            // Synchronize core lifecycle state upon successful key management operations
            if (method === "restoreWallet" || method === "unlockWallet") {
                bridge.isInitialized = true;
                bridgeCache.hadWallet = true;
                bridge.isLocked = false;
                if (method === "restoreWallet") {
                    bridge.activeSessionId = "";
                    bridge.hasSeedVault = true;
                    bridge.seedBackedUp = true;
                }
                bridge.ensureActiveSession(function () {
                    if (bridge._destroyed)
                        return;
                    if (method === "unlockWallet") {
                        bridge.refreshSdkInfo();
                    } else {
                        bridge.walletStateChanged();
                    }
                });
            } else if (method === "createWallet") {
                bridgeCache.hadWallet = true;
                bridge.hasSeedVault = true;
                bridge.seedBackedUp = false;
            } else if (method === "setSeedBackedUp") {
                bridge.seedBackedUp = !!(args && args.length > 0 && args[0]);
                bridge.walletStateChanged();
            } else if (method === "lockWallet") {
                bridge.isLocked = true;
                bridge.activeSessionId = "";
                bridge.walletStateChanged();
            }
        }
        if (callback)
            callback(parsed);
    }

    function _isEngineUninitializedError(parsed) {
        if (!parsed || parsed.ok !== false)
            return false;
        var err = String(parsed.error || "");
        return err.indexOf("Wallet engine is not initialized") !== -1;
    }

    // Non-blocking Dispatch Method (uses logos.callModuleAsync when available)
    function invoke(method, args, callback) {
        if (!isHostAvailable) {
            var unavailableErr = {
                ok: false,
                error: "Host module 'e_wallet_core' is not available. Ensure application is launched within Logos Basecamp or standalone runner."
            };
            bridge.errorOccurred(method, unavailableErr.error);
            if (callback)
                callback(unavailableErr);
            return unavailableErr;
        }

        try {
            _callRaw(method, args, function (rawResult) {
                var parsed = parseJsonResult(rawResult);

                // Cold-start fallback ONLY when the backend engine handle is actually null (m_engine == nullptr).
                // Always initialize with empty password so existing encrypted keystores open in locked state
                // without attempting to decrypt them under a wrong or new password.
                if ((method === "unlockWallet" || method === "restoreWallet" || method === "createWallet") && _isEngineUninitializedError(parsed)) {
                    _callRaw("initEngine", [bridge.dataDir, ""], function (initRaw) {
                        var initParsed = parseJsonResult(initRaw);
                        if (initParsed && initParsed.ok === true) {
                            _callRaw(method, args, function (retryRaw) {
                                _finalizeInvoke(method, args, parseJsonResult(retryRaw), callback);
                            });
                        } else {
                            _finalizeInvoke(method, args, initParsed || parsed, callback);
                        }
                    });
                    return;
                }

                _finalizeInvoke(method, args, parsed, callback);
            });
        } catch (err) {
            var errStr = String(err);
            bridge.errorOccurred(method, errStr);
            var errObj = {
                ok: false,
                error: errStr
            };
            if (callback)
                callback(errObj);
            return errObj;
        }
    }
}
