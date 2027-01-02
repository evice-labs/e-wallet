import QtQuick

Item {
    id: nftStore

    required property var bridge
    required property var accountStore
    property var storageBridge: null

    property var collections: []
    property var nfts: []
    property var pendingCredits: []
    property var _rawPendingCredits: []
    property var nftPrograms: []
    property var mintCollections: []
    property bool isLoadingMintCollections: false
    property var copyInfoByKey: ({})
    // Pictures of single copies, by copyKeyForItem. resolvedMediaByKey has one picture per collection.
    property var copyMediaByKey: ({})
    property var _copyInfoWaiting: ({})
    property var _copyInfoAsked: ({})
    property var _copyInfoSettled: ({})
    property string scopeFilter: "all" // "active" | "all"
    property string selectedCollectionId: ""
    property bool isLoading: false
    property bool isSwitchingScope: false
    property bool isClaiming: false
    property bool isSubmitting: false
    property bool isGeneratingProof: false
    property bool isVerifyingProof: false
    property var lastGeneratedProof: null
    property var lastVerificationOutcome: null
    property string lastError: ""

    onLastErrorChanged: {
        if (lastError.length > 0)
            lastErrorTimer.restart();
        else
            lastErrorTimer.stop();
    }

    Timer {
        id: lastErrorTimer
        interval: 4000
        repeat: false
        onTriggered: nftStore.lastError = ""
    }

    // Logos Storage & Privacy-First NFT Media State
    property bool centralizedMediaEnabled: true
    property bool allowCentralizedMediaForPrivate: false
    property string logosStorageApiUrl: "http://127.0.0.1:8080"
    property int maxMetadataBytes: 1048576
    property int maxMediaBytes: 16777216
    property string mediaDisclosureText: "Fetching NFT metadata or media from centralized HTTP/HTTPS hosts reveals your IP address, fetch timing, and requested asset URLs to the host operator. Decentralized Logos Storage (logos:// / cid:) fetches use peer-to-peer transport (and Mix routing for private accounts). Centralized fetching can be disabled anytime and is never performed automatically for private accounts."
    property var resolvedMediaByKey: ({})
    property var _resolvingMediaKeys: ({})
    property bool isSavingMediaPolicy: false

    signal nftsUpdated
    signal mediaPolicyUpdated
    signal nftTransferSuccess(string txHash, string detail, string destination, string routeStr, string fromAccount, string definitionId)
    signal nftReceiveSuccess(string txHash, string detail, string sender, string routeStr, string recipientAccountId)
    signal nftInitSuccess(string txHash, string accountId, string definitionId)
    signal nftClaimSuccess(string txHash, string collectionName, string holdingAccountId, string payerAccountId, string definitionId)

    function formatError(err, fallback) {
        var raw = String(err || "").trim();
        if (!raw)
            return fallback;
        return (bridge && typeof bridge.formatConciseError === "function") ? bridge.formatConciseError(raw) : raw;
    }

    Connections {
        target: bridge
        function onWalletStateChanged() {
            if (bridge && bridge.isInitialized && !bridge.isLocked) {
                nftStore.refreshAll();
            } else {
                nftStore.collections = [];
                nftStore.nfts = [];
                nftStore.pendingCredits = [];
                nftStore._rawPendingCredits = [];
                nftStore.mintCollections = [];
                nftStore.copyInfoByKey = ({});
                nftStore._forgetCopyMedia();
                nftStore.selectedCollectionId = "";
                nftStore.resolvedMediaByKey = ({});
                nftStore._resolvingMediaKeys = ({});
                nftStore.lastGeneratedProof = null;
                nftStore.lastVerificationOutcome = null;
                nftStore.isGeneratingProof = false;
                nftStore.isVerifyingProof = false;
                nftStore.isSwitchingScope = false;
                nftStore.lastError = "";
            }
        }
    }

    Connections {
        target: accountStore
        function onActiveAccountChanged() {
            if (nftStore.scopeFilter === "active" && bridge && bridge.isInitialized && !bridge.isLocked) {
                nftStore.isSwitchingScope = true;
                nftStore.refreshCollections();
            }
        }
        function onDeletedAccountsChanged() {
            if (bridge && bridge.isInitialized && !bridge.isLocked) {
                nftStore.refreshCollections();
                nftStore.refreshPendingCredits();
            }
        }
    }

    function cleanAccountId(accountId) {
        return String(accountId || "").replace(/^public\//i, "").replace(/^private\//i, "").replace(/^publickey\//i, "").replace(/^privatekeys\//i, "").trim();
    }

    function _isHiddenAccount(accountId) {
        var deleted = (accountStore && Array.isArray(accountStore.deletedAccounts)) ? accountStore.deletedAccounts : [];
        if (deleted.length === 0)
            return false;
        var clean = cleanAccountId(accountId);
        if (!clean)
            return false;
        for (var i = 0; i < deleted.length; i++) {
            if (cleanAccountId(deleted[i]) === clean)
                return true;
        }
        return false;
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

    function _mediaStatusOverride(mediaRes) {
        if (!mediaRes || !mediaRes.status)
            return null;
        var effectiveStatus = (mediaRes.image_status && (mediaRes.status === "resolved" || mediaRes.status === "cached")) ? String(mediaRes.image_status) : String(mediaRes.status);
        if (effectiveStatus === "centralized_disabled") {
            return {
                label: "Centralized Media Disabled",
                severity: "warning",
                isHealthy: false,
                detail: mediaRes.error ? String(mediaRes.error) : "Centralized HTTP/HTTPS media fetching is disabled in Settings."
            };
        }
        if (effectiveStatus === "centralized_blocked_private") {
            return {
                label: "Private Account Protected",
                severity: "warning",
                isHealthy: false,
                detail: mediaRes.error ? String(mediaRes.error) : "Centralized media hosts are never contacted for Private accounts unless explicitly opted in via Settings."
            };
        }
        if (effectiveStatus === "payload_too_large") {
            return {
                label: "Media Exceeds Limit",
                severity: "danger",
                isHealthy: false,
                detail: mediaRes.error ? String(mediaRes.error) : "NFT metadata or artwork exceeds the documented wallet payload size limit."
            };
        }
        if (effectiveStatus === "requires_storage_module") {
            return {
                label: "Logos Storage Offline",
                severity: "warning",
                isHealthy: false,
                detail: "Enable the Logos Storage module in Basecamp or configure a local Logos Storage API endpoint to fetch decentralized media."
            };
        }
        if (effectiveStatus === "unsupported_scheme") {
            return {
                label: "Unsupported URI Scheme",
                severity: "danger",
                isHealthy: false,
                detail: mediaRes.error ? String(mediaRes.error) : "Metadata URI uses an unsupported scheme."
            };
        }
        if (effectiveStatus === "invalid_metadata") {
            return {
                label: "Invalid Metadata JSON",
                severity: "danger",
                isHealthy: false,
                detail: mediaRes.error ? String(mediaRes.error) : "Metadata document failed strict schema validation."
            };
        }
        if (effectiveStatus === "fetch_failed") {
            return {
                label: "Media Fetch Failed",
                severity: "warning",
                isHealthy: false,
                detail: mediaRes.error ? String(mediaRes.error) : "Unable to retrieve off-chain NFT metadata or media."
            };
        }
        if (effectiveStatus === "cached" || effectiveStatus === "resolved") {
            return {
                label: effectiveStatus === "cached" ? "Media Cached" : "Media Ready",
                severity: "ok",
                isHealthy: true,
                detail: ""
            };
        }
        return null;
    }

    function metadataStatusInfo(statusObj, mediaRes) {
        var mediaOverride = _mediaStatusOverride(mediaRes);
        if (mediaOverride)
            return mediaOverride;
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

    function mediaKeyForItem(item) {
        if (!item)
            return "";
        var uri = (item.metadata && item.metadata.uri) ? String(item.metadata.uri).trim() : "";
        var priv = item.privacy === "private" ? "priv" : "pub";
        return priv + "::" + String(item.definition_id || "") + "::" + uri;
    }

    function awaitsPerCopyPicture(item) {
        if (!item || !item.has_per_copy_picture || item.privacy === "private")
            return false;
        var key = copyKeyForItem(item);
        if (!key)
            return false;
        return !copyMediaByKey[key] && !_copyInfoSettled[key];
    }

    function getResolvedMedia(item) {
        var key = mediaKeyForItem(item);
        if (!key)
            return null;
        var colMedia = resolvedMediaByKey[key] || null;
        var copyMedia = copyMediaByKey[copyKeyForItem(item)] || null;
        if (copyMedia) {
            if (colMedia && !copyMedia.parsed_metadata && colMedia.parsed_metadata) {
                var merged = Object.assign({}, copyMedia);
                merged.parsed_metadata = colMedia.parsed_metadata;
                if (!merged.metadata_cached_path && colMedia.metadata_cached_path)
                    merged.metadata_cached_path = colMedia.metadata_cached_path;
                return merged;
            }
            return copyMedia;
        }
        if (awaitsPerCopyPicture(item))
            return null;
        return colMedia;
    }

    function _storeResolvedMedia(key, mediaObj) {
        if (!key)
            return;
        var copy = Object.assign({}, resolvedMediaByKey);
        copy[key] = mediaObj;
        resolvedMediaByKey = copy;
    }

    function refreshAll() {
        if (!bridge || !bridge.isInitialized || bridge.isLocked)
            return;
        refreshMediaPolicy();
        refreshPrograms();
        refreshCollections();
        refreshPendingCredits();
    }

    function refreshMediaPolicy(callback) {
        if (!bridge)
            return;
        bridge.invoke("getMediaPrivacyPolicy", [], function (res) {
            if (res && res.ok) {
                if (res.centralized_media_fetch_enabled !== undefined)
                    nftStore.centralizedMediaEnabled = !!res.centralized_media_fetch_enabled;
                if (res.allow_centralized_media_for_private_accounts !== undefined)
                    nftStore.allowCentralizedMediaForPrivate = !!res.allow_centralized_media_for_private_accounts;
                if (res.logos_storage_api_url !== undefined)
                    nftStore.logosStorageApiUrl = String(res.logos_storage_api_url || "");
                if (res.max_metadata_bytes !== undefined)
                    nftStore.maxMetadataBytes = Number(res.max_metadata_bytes);
                if (res.max_media_bytes !== undefined)
                    nftStore.maxMediaBytes = Number(res.max_media_bytes);
                if (res.disclosure)
                    nftStore.mediaDisclosureText = String(res.disclosure);
                nftStore.mediaPolicyUpdated();
            }
            if (callback)
                callback(res);
        });
    }

    function updateMediaPolicy(centralizedEnabled, allowPrivate, storageUrl, callback) {
        if (!bridge || nftStore.isSavingMediaPolicy)
            return;
        nftStore.isSavingMediaPolicy = true;
        bridge.invoke("setMediaPrivacyPolicy", [!!centralizedEnabled, !!allowPrivate, String(storageUrl || "")], function (res) {
            nftStore.isSavingMediaPolicy = false;
            if (res && res.ok) {
                nftStore.centralizedMediaEnabled = !!res.centralized_media_fetch_enabled;
                nftStore.allowCentralizedMediaForPrivate = !!res.allow_centralized_media_for_private_accounts;
                nftStore.logosStorageApiUrl = String(res.logos_storage_api_url || "");
                nftStore.resolvedMediaByKey = ({});
                nftStore._resolvingMediaKeys = ({});
                nftStore._forgetCopyMedia();
                nftStore.mediaPolicyUpdated();
                _resolveVisibleItemsMedia();
            }
            if (callback)
                callback(res);
        });
    }

    function uploadMediaFile(filePath, mimeType, advertise, callback) {
        if (!bridge)
            return;
        bridge.invoke("uploadNftMedia", [String(filePath || ""), String(mimeType || ""), advertise !== false], function (res) {
            if (res && res.ok) {
                if (callback)
                    callback(res);
                return;
            }
            if (nftStore.storageBridge) {
                nftStore.storageBridge.uploadFile(filePath, advertise !== false, function (sbRes) {
                    if (callback)
                        callback(sbRes);
                });
            } else if (callback) {
                callback(res || {
                    ok: false,
                    error: "Logos Storage unavailable"
                });
            }
        });
    }

    function _finishBackAssetViaStorageModule(itemKey, metadataRes, isPriv, standardStr, callback) {
        if (!nftStore.storageBridge || !metadataRes || metadataRes.back_image_status !== "requires_storage_module" || !metadataRes.back_image_cid || !metadataRes.back_image_staging_path) {
            _storeResolvedMedia(itemKey, metadataRes);
            if (callback)
                callback(metadataRes);
            return;
        }
        nftStore.storageBridge.downloadCidToPath(metadataRes.back_image_cid, metadataRes.back_image_staging_path, nftStore.maxMediaBytes, isPriv, function (dlBack) {
            if (!dlBack || !dlBack.ok) {
                var mergedBackErr = Object.assign({}, metadataRes);
                mergedBackErr.back_image_status = (dlBack && dlBack.status) ? String(dlBack.status) : "requires_storage_module";
                _storeResolvedMedia(itemKey, mergedBackErr);
                if (callback)
                    callback(mergedBackErr);
                return;
            }
            bridge.invoke("ingestNftMediaFile", [metadataRes.back_image_uri || ("logos://" + metadataRes.back_image_cid), "asset", metadataRes.back_image_staging_path, dlBack.mime_type || "", standardStr, isPriv], function (ingBack) {
                var merged = Object.assign({}, metadataRes);
                if (ingBack && ingBack.ok) {
                    merged.back_image_status = "resolved";
                    merged.back_image_local_path = ingBack.local_path ? String(ingBack.local_path) : "";
                    merged.back_image_preview = ingBack.preview || null;
                    merged.back_image_mime_type = ingBack.mime_type ? String(ingBack.mime_type) : "";
                    merged.back_image_size_bytes = Number(ingBack.size_bytes || 0);
                } else {
                    merged.back_image_status = "fetch_failed";
                }
                _storeResolvedMedia(itemKey, merged);
                if (callback)
                    callback(merged);
            });
        });
    }

    function _finishAssetViaStorageModule(itemKey, metadataRes, isPriv, standardStr, callback) {
        if (!nftStore.storageBridge || !metadataRes || metadataRes.image_status !== "requires_storage_module" || !metadataRes.image_cid || !metadataRes.image_staging_path) {
            _finishBackAssetViaStorageModule(itemKey, metadataRes, isPriv, standardStr, callback);
            return;
        }
        nftStore.storageBridge.downloadCidToPath(metadataRes.image_cid, metadataRes.image_staging_path, nftStore.maxMediaBytes, isPriv, function (dlAsset) {
            if (!dlAsset || !dlAsset.ok) {
                var mergedErr = Object.assign({}, metadataRes);
                mergedErr.image_status = (dlAsset && dlAsset.status) ? String(dlAsset.status) : "requires_storage_module";
                if (dlAsset && dlAsset.error)
                    mergedErr.error = String(dlAsset.error);
                _finishBackAssetViaStorageModule(itemKey, mergedErr, isPriv, standardStr, callback);
                return;
            }
            bridge.invoke("ingestNftMediaFile", [metadataRes.image_uri || ("logos://" + metadataRes.image_cid), "asset", metadataRes.image_staging_path, dlAsset.mime_type || "", standardStr, isPriv], function (ingAsset) {
                var merged = Object.assign({}, metadataRes);
                if (ingAsset && ingAsset.ok) {
                    merged.image_status = "resolved";
                    merged.image_local_path = ingAsset.local_path ? String(ingAsset.local_path) : "";
                    merged.image_preview = ingAsset.preview || null;
                    merged.image_mime_type = ingAsset.mime_type ? String(ingAsset.mime_type) : "";
                    merged.image_size_bytes = Number(ingAsset.size_bytes || 0);
                    _storeResolvedMedia(itemKey, merged);
                } else {
                    merged.image_status = "fetch_failed";
                    merged.error = (ingAsset && ingAsset.error) ? String(ingAsset.error) : "Failed ingesting staged artwork";
                }
                _finishBackAssetViaStorageModule(itemKey, merged, isPriv, standardStr, callback);
            });
        });
    }

    function _isResolvedMediaComplete(mediaObj) {
        if (!mediaObj)
            return false;
        var st = String(mediaObj.status || "");
        if (st !== "resolved" && st !== "cached")
            return false;
        var imgSt = String(mediaObj.image_status || "");
        var backSt = String(mediaObj.back_image_status || "");
        if (imgSt === "requires_storage_module" || imgSt === "fetch_failed")
            return false;
        if (backSt === "requires_storage_module" || backSt === "fetch_failed")
            return false;
        return true;
    }

    function resolveMetadataForItem(item, forceRefresh, callback) {
        if (!bridge || !item)
            return;
        var uri = (item.metadata && item.metadata.uri) ? String(item.metadata.uri).trim() : "";
        if (!uri)
            return;
        var key = mediaKeyForItem(item);
        if (!forceRefresh && _isResolvedMediaComplete(resolvedMediaByKey[key])) {
            if (callback)
                callback(resolvedMediaByKey[key]);
            return;
        }
        if (_resolvingMediaKeys[key])
            return;
        _resolvingMediaKeys[key] = true;

        var standardStr = (item.metadata && item.metadata.standard) ? String(item.metadata.standard) : "simple";
        var isPriv = item.privacy === "private";

        function finish(resObj) {
            delete _resolvingMediaKeys[key];
            if (resObj)
                _storeResolvedMedia(key, resObj);
            if (callback)
                callback(resObj);
        }

        bridge.invoke("resolveNftMetadata", [uri, standardStr, isPriv], function (res) {
            if (!res || res.ok === false) {
                finish({
                    status: "fetch_failed",
                    uri: uri,
                    error: (res && res.error) ? String(res.error) : "Metadata resolution error"
                });
                return;
            }
            if (res.status === "requires_storage_module" && nftStore.storageBridge && res.cid && res.staging_path) {
                nftStore.storageBridge.downloadCidToPath(res.cid, res.staging_path, nftStore.maxMetadataBytes, isPriv, function (dlMeta) {
                    if (!dlMeta || !dlMeta.ok) {
                        var offlineRes = Object.assign({}, res);
                        offlineRes.status = (dlMeta && dlMeta.status) ? String(dlMeta.status) : "requires_storage_module";
                        if (dlMeta && dlMeta.error)
                            offlineRes.error = String(dlMeta.error);
                        finish(offlineRes);
                        return;
                    }
                    bridge.invoke("ingestNftMediaFile", [uri, "metadata", res.staging_path, dlMeta.mime_type || "application/json", standardStr, isPriv], function (ingMeta) {
                        if (!ingMeta || !ingMeta.ok) {
                            finish({
                                status: "invalid_metadata",
                                uri: uri,
                                error: (ingMeta && ingMeta.error) ? String(ingMeta.error) : "Invalid metadata JSON"
                            });
                            return;
                        }
                        var combined = {
                            ok: true,
                            status: "resolved",
                            uri: uri,
                            is_private_account: isPriv,
                            source_kind: "logos_storage",
                            from_cache: false,
                            metadata_cached_path: ingMeta.local_path || "",
                            parsed_metadata: ingMeta.parsed_metadata || null,
                            image_uri: ingMeta.image_uri || "",
                            image_status: ingMeta.image_status || "",
                            image_local_path: ingMeta.image_local_path || "",
                            image_preview: ingMeta.image_preview || null,
                            image_cid: ingMeta.image_cid || "",
                            image_staging_path: ingMeta.image_staging_path || "",
                            back_image_uri: ingMeta.back_image_uri || "",
                            back_image_status: ingMeta.back_image_status || "",
                            back_image_local_path: ingMeta.back_image_local_path || "",
                            back_image_preview: ingMeta.back_image_preview || null,
                            back_image_cid: ingMeta.back_image_cid || "",
                            back_image_staging_path: ingMeta.back_image_staging_path || "",
                            disclosure: res.disclosure || nftStore.mediaDisclosureText
                        };
                        delete _resolvingMediaKeys[key];
                        _finishAssetViaStorageModule(key, combined, isPriv, standardStr, callback);
                    });
                });
                return;
            }
            if ((res.status === "resolved" || res.status === "cached") && (res.image_status === "requires_storage_module" || res.back_image_status === "requires_storage_module")) {
                delete _resolvingMediaKeys[key];
                _finishAssetViaStorageModule(key, res, isPriv, standardStr, callback);
                return;
            }
            finish(res);
        });
    }

    function _resolveVisibleItemsMedia() {
        if (!Array.isArray(nftStore.nfts))
            return;
        var limit = Math.min(nftStore.nfts.length, 24);
        for (var i = 0; i < limit; i++) {
            var item = nftStore.nfts[i];
            resolveMetadataForItem(item, false, null);
            // A private account's copy is only looked up when its details are opened: asking for it names the account.
            if (item && item.privacy !== "private" && !_copyInfoAsked[copyKeyForItem(item)])
                fetchMintedCopyInfo(item, null);
        }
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

    function setScopeFilter(nextScope) {
        var target = (nextScope === "active") ? "active" : "all";
        if (target === nftStore.scopeFilter)
            return;
        nftStore.scopeFilter = target;
        nftStore.isSwitchingScope = true;
        nftStore.refreshCollections();
    }

    function refreshCollections() {
        if (!bridge || !bridge.isInitialized || bridge.isLocked) {
            nftStore.isSwitchingScope = false;
            return;
        }
        nftStore.isLoading = true;
        var filterId = _activeFilterId();
        bridge.invoke("listNftCollections", [filterId], function (res) {
            nftStore.isLoading = false;
            nftStore.isSwitchingScope = false;
            if (res && res.ok && Array.isArray(res.collections)) {
                var filteredCollections = [];
                var flat = [];
                var hasSelected = false;
                for (var i = 0; i < res.collections.length; i++) {
                    var col = res.collections[i];
                    var rawItems = Array.isArray(col.items) ? col.items : [];
                    var visibleItems = [];
                    var ownedCount = 0;
                    var masterCount = 0;
                    var copyCount = 0;
                    for (var j = 0; j < rawItems.length; j++) {
                        var item = rawItems[j];
                        if (_isHiddenAccount(item && item.holding_account_id))
                            continue;
                        visibleItems.push(item);
                        flat.push(item);
                        if (item.is_owned)
                            ownedCount++;
                        if (item.holding_kind && item.holding_kind.kind === "master")
                            masterCount++;
                        else
                            copyCount++;
                    }
                    if (visibleItems.length === 0)
                        continue;
                    var updatedCol = Object.assign({}, col);
                    updatedCol.items = visibleItems;
                    updatedCol.owned_count = ownedCount;
                    updatedCol.master_count = masterCount;
                    updatedCol.copy_count = copyCount;
                    filteredCollections.push(updatedCol);
                    if (updatedCol.definition_id === nftStore.selectedCollectionId) {
                        hasSelected = true;
                    }
                }
                nftStore.collections = filteredCollections;
                nftStore.nfts = flat;
                if (!hasSelected) {
                    nftStore.selectedCollectionId = "";
                }
                nftStore.lastError = "";
                nftStore.nftsUpdated();
                _resolveVisibleItemsMedia();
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
                nftStore._rawPendingCredits = res.credits.slice();
                var visibleCredits = [];
                for (var i = 0; i < res.credits.length; i++) {
                    var credit = res.credits[i];
                    if (!_isHiddenAccount(credit && credit.recipient_account_id))
                        visibleCredits.push(credit);
                }
                nftStore.pendingCredits = visibleCredits;
            }
        });
    }

    function claimPendingCredits(callback) {
        if (!bridge || nftStore.isClaiming)
            return;
        var rawSnapshot = Array.isArray(nftStore._rawPendingCredits) ? nftStore._rawPendingCredits.slice() : [];
        nftStore.isClaiming = true;
        bridge.invoke("claimPendingNftCredits", [], function (res) {
            nftStore.isClaiming = false;
            if (res && res.ok && Array.isArray(res.tx_hashes)) {
                var matchedCount = res.tx_hashes.length === rawSnapshot.length;
                for (var i = 0; i < res.tx_hashes.length; i++) {
                    var txHash = String(res.tx_hashes[i] || "");
                    if (!txHash)
                        continue;
                    var credit = matchedCount ? rawSnapshot[i] : null;
                    if (credit && _isHiddenAccount(credit.recipient_account_id))
                        continue;
                    var recId = (credit && credit.recipient_account_id) ? String(credit.recipient_account_id) : nftStore._activeFilterId();
                    var defId = (credit && credit.definition_id) ? String(credit.definition_id) : "";
                    var detail = defId ? ("Receive (" + nftStore.shortId(defId) + ")") : "Receive Pending NFT";
                    nftStore.nftReceiveSuccess(txHash, detail, "Unknown Sender", "Pending ➝ Private", recId);
                }
            }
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
                            nftStore.nftTransferSuccess(doneRes.tx_hash, "Transfer (" + nftStore.shortId(definitionId) + ")", toInput, (fromPrivacy === "private" ? "Private" : "Public") + " ➝ NFT Recipient", fromAccount, definitionId);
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

    function getMembershipPublicKey(collectionId, programId, callback) {
        if (!bridge)
            return;
        bridge.invoke("getNftMembershipPublicKey", [String(collectionId || "").trim(), String(programId || "").trim()], function (res) {
            if (callback)
                callback(res);
        });
    }

    function generateMembershipProof(collectionId, contextStr, validityBlocks, optionsObj, callback) {
        if (!bridge || nftStore.isGeneratingProof)
            return;
        nftStore.isGeneratingProof = true;
        var col = String(collectionId || "").trim();
        var ctx = String(contextStr || "").trim();
        var win = Number(validityBlocks || 1200);
        var optsJson = (optionsObj && typeof optionsObj === "object") ? JSON.stringify(optionsObj) : "";
        bridge.invoke("generateNftMembershipProof", [col, ctx, win, optsJson], function (res) {
            nftStore.isGeneratingProof = false;
            if (res && res.ok) {
                nftStore.lastGeneratedProof = res;
            }
            if (callback)
                callback(res);
        });
    }

    function verifyMembershipProof(proofPayload, expectedCollectionId, expectedContext, optionsObj, callback) {
        if (!bridge || nftStore.isVerifyingProof)
            return;
        nftStore.isVerifyingProof = true;
        var payload = String(proofPayload || "").trim();
        var col = String(expectedCollectionId || "").trim();
        var ctx = String(expectedContext || "").trim();
        var optsJson = (optionsObj && typeof optionsObj === "object") ? JSON.stringify(optionsObj) : "";
        bridge.invoke("verifyNftMembershipProof", [payload, col, ctx, optsJson], function (res) {
            nftStore.isVerifyingProof = false;
            if (res && res.ok) {
                nftStore.lastVerificationOutcome = res;
            }
            if (callback)
                callback(res);
        });
    }

    function copyKeyForItem(item) {
        if (!item)
            return "";
        return String(item.holding_account_id || "") + "::" + String(item.definition_id || "");
    }

    function _forgetCopyMedia() {
        copyMediaByKey = ({});
        _copyInfoAsked = ({});
        _copyInfoSettled = ({});
    }

    function _markCopyInfoSettled(key) {
        if (!key || _copyInfoSettled[key])
            return;
        var next = Object.assign({}, _copyInfoSettled);
        next[key] = true;
        _copyInfoSettled = next;
    }

    function _resolveCopyPicture(item, uri) {
        var key = copyKeyForItem(item);
        bridge.invoke("resolveNftMetadata", [String(uri), "simple", item.privacy === "private"], function (picRes) {
            if (picRes && picRes.ok && (picRes.image_preview || picRes.image_local_path) && copyInfoByKey[key]) {
                var next = Object.assign({}, copyMediaByKey);
                next[key] = picRes;
                copyMediaByKey = next;
            }
            _markCopyInfoSettled(key);
        });
    }

    function getCopyInfo(item) {
        var key = copyKeyForItem(item);
        return key ? (copyInfoByKey[key] || null) : null;
    }

    function getMintCollectionByDefinition(definitionId) {
        var defId = String(definitionId || "").trim();
        if (!defId || !Array.isArray(nftStore.mintCollections))
            return null;
        for (var i = 0; i < nftStore.mintCollections.length; i++) {
            var col = nftStore.mintCollections[i];
            if (col && String(col.definition_id || "") === defId)
                return col;
        }
        return null;
    }

    function refreshMintCollections(callback) {
        if (!bridge || !bridge.isInitialized || bridge.isLocked)
            return;
        nftStore.isLoadingMintCollections = true;
        bridge.invoke("listKnownMintCollections", [], function (res) {
            nftStore.isLoadingMintCollections = false;
            if (res && res.ok && Array.isArray(res.collections)) {
                nftStore.mintCollections = res.collections;
            }
            if (callback)
                callback(res);
        });
    }

    function inspectMintCollection(configOrDefId, callback) {
        if (!bridge)
            return;
        var target = String(configOrDefId || "").trim();
        bridge.invoke("inspectMintCollection", [target], function (res) {
            if (callback)
                callback(res);
        });
    }

    function fetchMintedCopyInfo(item, callback) {
        if (!bridge || !item || !item.holding_account_id || !item.definition_id) {
            if (callback)
                callback(null);
            return;
        }
        var key = copyKeyForItem(item);
        if (_copyInfoWaiting[key]) {
            if (callback)
                _copyInfoWaiting[key].push(callback);
            return;
        }
        _copyInfoWaiting[key] = callback ? [callback] : [];
        bridge.invoke("getMintedCopyInfo", [String(item.holding_account_id), String(item.definition_id), ""], function (res) {
            var waiting = _copyInfoWaiting[key] || [];
            _copyInfoWaiting[key] = null;
            if (res && res.ok)
                _copyInfoAsked[key] = true;
            var info = (res && res.ok && res.copy_info) ? res.copy_info : null;
            if (info) {
                var nextMap = Object.assign({}, nftStore.copyInfoByKey);
                nextMap[key] = info;
                nftStore.copyInfoByKey = nextMap;
                if (info.preferred_picture_uri && !copyMediaByKey[key])
                    _resolveCopyPicture(item, info.preferred_picture_uri);
                else
                    _markCopyInfoSettled(key);
            } else {
                _markCopyInfoSettled(key);
            }
            for (var i = 0; i < waiting.length; i++)
                waiting[i](info);
        });
    }

    Timer {
        id: claimConfirmRefreshTimer
        interval: 2500
        repeat: false
        property string pendingTxHash: ""
        property int attempts: 0
        onTriggered: {
            if (!pendingTxHash || !bridge)
                return;
            var txHash = pendingTxHash;
            attempts++;
            bridge.invoke("getTransactionStatus", [txHash], function (stRes) {
                var status = (stRes && stRes.ok && stRes.status) ? String(stRes.status).toLowerCase() : "";
                if (status === "confirmed" || status === "finalized" || status === "applied" || status === "failed" || status === "reverted" || attempts >= 48) {
                    claimConfirmRefreshTimer.pendingTxHash = "";
                    claimConfirmRefreshTimer.attempts = 0;
                    nftStore.refreshCollections();
                    nftStore.refreshMintCollections();
                    nftStore.refreshPendingCredits();
                    if (accountStore)
                        accountStore.refreshAccounts();
                } else {
                    claimConfirmRefreshTimer.restart();
                }
            });
        }
    }

    function _watchClaimConfirmation(txHash) {
        if (!txHash)
            return;
        claimConfirmRefreshTimer.pendingTxHash = String(txHash);
        claimConfirmRefreshTimer.attempts = 0;
        claimConfirmRefreshTimer.restart();
    }

    function claimMintedNft(configId, collectionName, payerAccountId, holdingAccountId, promptStr, callback) {
        if (!bridge || nftStore.isSubmitting)
            return;
        nftStore.isSubmitting = true;
        var cleanCfg = String(configId || "").trim();
        var cleanColName = String(collectionName || "").trim();
        var cleanPayer = String(payerAccountId || "").replace(/^public\//i, "").replace(/^private\//i, "").trim();
        var cleanHolding = String(holdingAccountId || "").replace(/^public\//i, "").replace(/^private\//i, "").trim();
        var cleanPrompt = String(promptStr || "").trim();

        _withSessionAndPropose(cleanPayer, function (sessId, requestRetry) {
            if (typeof sessId === "object" && sessId.ok === false) {
                nftStore.isSubmitting = false;
                if (callback)
                    callback(sessId);
                return;
            }
            function sendClaimProposal() {
                bridge.invoke("claimMintedNft", [sessId, cleanCfg, cleanPayer, cleanHolding, cleanPrompt], function (res) {
                    if (res && res.error && String(res.error).toLowerCase().indexOf("session") !== -1) {
                        requestRetry(true);
                        return;
                    }
                    if (!res || !res.ok || !res.request_id) {
                        nftStore.isSubmitting = false;
                        if (callback)
                            callback(res || {
                                ok: false,
                                error: "NFT claim proposal failed"
                            });
                        return;
                    }
                    var reqId = res.request_id;
                    var claimedHolding = res.holding_account_id ? String(res.holding_account_id) : cleanHolding;
                    var claimedDef = res.definition_id ? String(res.definition_id) : cleanCfg;
                    var autoCreated = !!res.auto_created_holding;
                    bridge.invoke("submitApprovalDecision", [reqId, 1], function () {
                        _pollRequestCompletion(reqId, false, function (doneRes) {
                            if (doneRes && doneRes.ok && doneRes.tx_hash) {
                                if (autoCreated || (nftStore.scopeFilter === "active" && claimedHolding.length > 0 && claimedHolding !== nftStore._activeFilterId()))
                                    nftStore.scopeFilter = "all";
                                nftStore.nftClaimSuccess(doneRes.tx_hash, cleanColName || nftStore.shortId(claimedDef), claimedHolding, cleanPayer, claimedDef);
                                nftStore._watchClaimConfirmation(doneRes.tx_hash);
                                if (bridge)
                                    bridge.toastRequested("NFT claim submitted (" + nftStore.shortId(doneRes.tx_hash) + ")", "success");
                            }
                            if (callback)
                                callback(doneRes);
                        });
                    });
                });
            }
            if (cleanHolding.length > 0 && cleanHolding !== cleanPayer) {
                bridge.invoke("grantAccountAccess", [sessId, cleanHolding, "propose"], function () {
                    sendClaimProposal();
                });
            } else {
                sendClaimProposal();
            }
        }, false);
    }
}
