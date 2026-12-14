import QtQuick

Item {
    id: nftStore

    required property var bridge
    required property var accountStore

    property var collections: []
    property var nfts: []
    property var pendingCredits: []
    property var nftPrograms: []
    property string scopeFilter: "active" // "active" | "all"
    property string selectedCollectionId: ""
    property bool isLoading: false
    property bool isClaiming: false
    property bool isSubmitting: false
    property string lastError: ""

    signal nftsUpdated
    signal nftTransferSuccess(string txHash, string detail, string destination, string routeStr)
    signal nftInitSuccess(string txHash, string accountId, string definitionId)

    Connections {
        target: bridge
        function onWalletStateChanged() {
            if (bridge && bridge.isInitialized && !bridge.isLocked) {
                nftStore.refreshAll();
            } else {
                nftStore.collections = [];
                nftStore.nfts = [];
                nftStore.pendingCredits = [];
                nftStore.selectedCollectionId = "";
                nftStore.lastError = "";
            }
        }
    }

    Connections {
        target: accountStore
        function onActiveAccountChanged() {
            if (nftStore.scopeFilter === "active" && bridge && bridge.isInitialized && !bridge.isLocked) {
                nftStore.refreshCollections();
            }
        }
    }

    function _activeFilterId() {
        if (scopeFilter === "active" && accountStore && accountStore.activeAccount && accountStore.activeAccount.account_id) {
            return String(accountStore.activeAccount.account_id);
        }
        return "";
    }

    function shortId(idStr) {
        var s = String(idStr || "").trim();
        if (s.length <= 16)
            return s;
        return s.substring(0, 8) + "..." + s.substring(s.length - 6);
    }

    function metadataStatusInfo(statusObj) {
        if (!statusObj || !statusObj.status) {
            return {
                label: "Metadata Unverified",
                severity: "warning",
                isHealthy: false,
                detail: "Collection metadata state unavailable"
            };
        }
        var st = String(statusObj.status);
        if (st === "resolved") {
            return {
                label: "Metadata Ready",
                severity: "ok",
                isHealthy: true,
                detail: ""
            };
        }
        if (st === "missing_uri") {
            return {
                label: "Missing URI",
                severity: "warning",
                isHealthy: false,
                detail: "On-chain definition exists, but metadata URI is empty."
            };
        }
        if (st === "definition_missing") {
            return {
                label: "Missing Definition",
                severity: "danger",
                isHealthy: false,
                detail: "Collection definition actor was not found on-chain; showing raw holding identifier."
            };
        }
        if (st === "corrupt_definition") {
            return {
                label: "Corrupt Metadata",
                severity: "danger",
                isHealthy: false,
                detail: statusObj.reason ? String(statusObj.reason) : "Corrupt Borsh definition payload."
            };
        }
        return {
            label: "Metadata Unresolvable",
            severity: "danger",
            isHealthy: false,
            detail: statusObj.reason ? String(statusObj.reason) : "Failed to fetch collection definition from sequencer."
        };
    }

    function refreshAll() {
        if (!bridge || !bridge.isInitialized || bridge.isLocked)
            return;
        refreshPrograms();
        refreshCollections();
        refreshPendingCredits();
    }

    function refreshPrograms() {
        if (!bridge || bridge.isLocked)
            return;
        bridge.invoke("listNftPrograms", [], function (res) {
            if (res && res.ok && Array.isArray(res.programs)) {
                nftStore.nftPrograms = res.programs;
            }
        });
    }

    function refreshCollections() {
        if (!bridge || !bridge.isInitialized || bridge.isLocked)
            return;
        nftStore.isLoading = true;
        var filterId = _activeFilterId();
        bridge.invoke("listNftCollections", [filterId], function (res) {
            nftStore.isLoading = false;
            if (res && res.ok && Array.isArray(res.collections)) {
                nftStore.collections = res.collections;
                var flat = [];
                var hasSelected = false;
                for (var i = 0; i < res.collections.length; i++) {
                    var col = res.collections[i];
                    if (col.definition_id === nftStore.selectedCollectionId) {
                        hasSelected = true;
                    }
                    if (Array.isArray(col.items)) {
                        for (var j = 0; j < col.items.length; j++) {
                            flat.push(col.items[j]);
                        }
                    }
                }
                nftStore.nfts = flat;
                if (!hasSelected) {
                    nftStore.selectedCollectionId = "";
                }
                nftStore.lastError = "";
                nftStore.nftsUpdated();
            } else {
                nftStore.lastError = (res && res.error) ? String(res.error) : "Failed to load NFT holdings";
            }
        });
    }

    function refreshPendingCredits() {
        if (!bridge || !bridge.isInitialized || bridge.isLocked)
            return;
        bridge.invoke("listPendingNftCredits", [], function (res) {
            if (res && res.ok && Array.isArray(res.credits)) {
                nftStore.pendingCredits = res.credits;
            }
        });
    }

    function claimPendingCredits(callback) {
        if (!bridge || nftStore.isClaiming)
            return;
        nftStore.isClaiming = true;
        bridge.invoke("claimPendingNftCredits", [], function (res) {
            nftStore.isClaiming = false;
            nftStore.refreshCollections();
            nftStore.refreshPendingCredits();
            if (accountStore) {
                accountStore.refreshAccounts();
            }
            if (callback)
                callback(res);
        });
    }

    function getNftDetail(accountId, programId, callback) {
        if (!bridge)
            return;
        bridge.invoke("getNftDetail", [accountId || "", programId || ""], function (res) {
            if (callback)
                callback(res);
        });
    }

    function registerNftProgram(programId, callback) {
        if (!bridge)
            return;
        bridge.invoke("registerNftProgram", [String(programId || "").trim()], function (res) {
            if (res && res.ok) {
                nftStore.refreshAll();
            }
            if (callback)
                callback(res);
        });
    }

    function _withSessionAndPropose(accountId, fn, isRetry) {
        bridge.ensureActiveSession(function (sessRes) {
            var sessId = (sessRes && sessRes.session_id) ? sessRes.session_id : bridge.activeSessionId;
            if (!sessId) {
                if (fn)
                    fn({
                        ok: false,
                        error: "No active wallet session"
                    }, null);
                return;
            }
            var cleanAcc = String(accountId || "").replace(/^public\//i, "").replace(/^private\//i, "");
            bridge.invoke("grantAccountAccess", [sessId, cleanAcc, "propose"], function () {
                fn(sessId, function (retryNeeded) {
                    if (retryNeeded && !isRetry) {
                        bridge.activeSessionId = "";
                        _withSessionAndPropose(accountId, fn, true);
                    }
                });
            });
        });
    }

    Timer {
        id: nftPollTimer
        interval: 500
        repeat: false
        property var callback: null
        onTriggered: {
            if (callback)
                callback();
        }
    }

    function _pollRequestCompletion(reqId, isPrivateRoute, onDone) {
        var attempts = 0;
        var maxAttempts = isPrivateRoute ? 3600 : 240;
        function poll() {
            bridge.invoke("getRequestStatus", [reqId], function (stRes) {
                attempts++;
                if (stRes && stRes.ok) {
                    if ((stRes.status === "submitted" || stRes.status === "confirmed") && stRes.tx_hash) {
                        nftStore.isSubmitting = false;
                        nftStore.refreshCollections();
                        if (accountStore)
                            accountStore.refreshAccounts();
                        onDone({
                            ok: true,
                            tx_hash: stRes.tx_hash
                        });
                        return;
                    }
                    if (stRes.status === "failed" || stRes.status === "rejected" || stRes.status === "cancelled") {
                        nftStore.isSubmitting = false;
                        onDone({
                            ok: false,
                            error: stRes.reason || ("Request " + stRes.status)
                        });
                        return;
                    }
                }
                if (attempts < maxAttempts) {
                    nftPollTimer.callback = poll;
                    nftPollTimer.restart();
                } else {
                    nftStore.isSubmitting = false;
                    onDone({
                        ok: false,
                        error: "NFT transaction timed out"
                    });
                }
            });
        }
        nftPollTimer.callback = poll;
        nftPollTimer.restart();
    }

    function transferNft(fromAccount, fromPrivacy, toInput, programId, definitionId, callback) {
        if (!bridge || nftStore.isSubmitting)
            return;
        nftStore.isSubmitting = true;
        var prefix = (fromPrivacy === "private") ? "Private/" : "Public/";
        var fromFormatted = prefix + String(fromAccount || "").replace(/^public\//i, "").replace(/^private\//i, "");

        _withSessionAndPropose(fromAccount, function (sessId, requestRetry) {
            if (typeof sessId === "object" && sessId.ok === false) {
                nftStore.isSubmitting = false;
                if (callback)
                    callback(sessId);
                return;
            }
            bridge.invoke("transferNft", [sessId, fromFormatted, toInput, programId || "", definitionId || ""], function (res) {
                if (res && res.error && String(res.error).toLowerCase().indexOf("session") !== -1) {
                    requestRetry(true);
                    return;
                }
                if (!res || !res.ok || !res.request_id) {
                    nftStore.isSubmitting = false;
                    if (callback)
                        callback(res || {
                            ok: false,
                            error: "NFT transfer proposal failed"
                        });
                    return;
                }
                var reqId = res.request_id;
                bridge.invoke("submitApprovalDecision", [reqId, 1], function () {
                    var isPrivRoute = (fromPrivacy === "private") || String(toInput || "").toLowerCase().indexOf("private/") === 0 || String(toInput || "").indexOf(":") !== -1;
                    _pollRequestCompletion(reqId, isPrivRoute, function (doneRes) {
                        if (doneRes && doneRes.ok && doneRes.tx_hash) {
                            nftStore.nftTransferSuccess(doneRes.tx_hash, "NFT Transfer (" + nftStore.shortId(definitionId) + ")", toInput, (fromPrivacy === "private" ? "Private" : "Public") + " ➝ NFT Recipient");
                        }
                        if (callback)
                            callback(doneRes);
                    });
                });
            });
        }, false);
    }

    function initializeNftHolding(accountId, isPrivate, definitionId, programId, callback) {
        if (!bridge || nftStore.isSubmitting)
            return;
        nftStore.isSubmitting = true;
        var prefix = isPrivate ? "Private/" : "Public/";
        var accFormatted = prefix + String(accountId || "").replace(/^public\//i, "").replace(/^private\//i, "");

        _withSessionAndPropose(accountId, function (sessId, requestRetry) {
            if (typeof sessId === "object" && sessId.ok === false) {
                nftStore.isSubmitting = false;
                if (callback)
                    callback(sessId);
                return;
            }
            bridge.invoke("initializeNftHolding", [sessId, accFormatted, definitionId, programId || ""], function (res) {
                if (res && res.error && String(res.error).toLowerCase().indexOf("session") !== -1) {
                    requestRetry(true);
                    return;
                }
                if (!res || !res.ok || !res.request_id) {
                    nftStore.isSubmitting = false;
                    if (callback)
                        callback(res || {
                            ok: false,
                            error: "Initialize NFT holding failed"
                        });
                    return;
                }
                var reqId = res.request_id;
                bridge.invoke("submitApprovalDecision", [reqId, 1], function () {
                    _pollRequestCompletion(reqId, !!isPrivate, function (doneRes) {
                        if (doneRes && doneRes.ok && doneRes.tx_hash) {
                            nftStore.nftInitSuccess(doneRes.tx_hash, accountId, definitionId);
                        }
                        if (callback)
                            callback(doneRes);
                    });
                });
            });
        }, false);
    }
}
