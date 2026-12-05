import QtQuick

Item {
    id: controller

    required property var bridge
    required property var accountStore

    property string destinationInput: ""
    property string amountInput: ""
    property string selectedAsset: "native" // "native" | "token"
    property var selectedToken: null
    property string transferMode: "pub_to_pub" // "pub_to_pub", "pub_to_priv", "priv_to_pub", "priv_to_priv"
    property string resolvedTargetId: ""
    property string resolvedSubmitTarget: ""
    property string resolvedRecipientKind: ""
    property string lnsStatus: "idle" // "idle", "resolving", "resolved", "invalid"
    property string lnsMessage: ""
    property int gasLimitValue: 10000000
    property string estimatedGas: "10,000,000"
    property bool isSubmitting: false
    property string lastRequestId: ""
    property string lastTxHash: ""

    GasCalculator {
        id: gasCalc
    }

    signal transferSuccess(string txHashOrReqId, string sentAmount, string sentDestination)
    signal transferFailed(string reason)
    signal requestUnlock

    function calculateGas(mode, isToken) {
        return gasCalc.calculateTransferGas(mode, isToken);
    }

    function updateEstimatedGas() {
        var isPriv = transferMode === "priv_to_pub" || transferMode === "priv_to_priv";
        if (isPriv) {
            controller.estimatedGas = "500,000";
        } else {
            var limit = controller.gasLimitValue > 0 ? controller.gasLimitValue : 10000000;
            controller.estimatedGas = Number(limit).toLocaleString();
        }
    }

    onTransferModeChanged: {
        updateEstimatedGas();
    }

    function refreshGasLimit() {
        if (!bridge)
            return;
        bridge.invoke("getGasLimit", [], function (res) {
            if (res && res.ok && res.gas_limit) {
                controller.gasLimitValue = res.gas_limit;
                updateEstimatedGas();
            }
        });
    }

    // Automatically align default transfer mode when active account changes
    Connections {
        target: accountStore
        function onAccountSelected(acc) {
            controller.refreshRouteMode();
        }
        function onAccountsUpdated() {
            controller.refreshRouteMode();
        }
    }

    Component.onCompleted: {
        refreshRouteMode();
        refreshGasLimit();
    }

    function refreshRouteMode() {
        if (destinationInput.trim().length > 0) {
            autoDetectMode(destinationInput.trim());
        } else {
            updateDefaultMode();
        }
    }

    function updateDefaultMode() {
        var active = accountStore ? accountStore.activeAccount : null;
        var isSenderPriv = !!(active && (active.is_private === true || active.privacy === "private"));
        transferMode = isSenderPriv ? "priv_to_priv" : "pub_to_pub";
    }

    // Debounce timer for universal account and name resolution
    Timer {
        id: resolveDebounce
        interval: 300
        repeat: false
        onTriggered: controller.executeResolution()
    }

    onDestinationInputChanged: {
        var trimmed = destinationInput.trim();
        controller.resolvedSubmitTarget = "";
        controller.resolvedRecipientKind = "";
        if (trimmed.length === 0) {
            lnsStatus = "idle";
            lnsMessage = "";
            resolvedTargetId = "";
            updateDefaultMode();
            return;
        }

        if (trimmed.endsWith(".lez")) {
            lnsStatus = "resolving";
            lnsMessage = "Resolving .lez...";
            resolveDebounce.restart();
        } else {
            var clientRes = resolveClientSide(trimmed);
            if (clientRes) {
                applyResolution(clientRes);
            } else {
                lnsStatus = "idle";
                lnsMessage = "";
                resolvedTargetId = "";
            }
            resolveDebounce.restart();
        }
    }

    function autoDetectMode(targetId) {
        var active = accountStore ? accountStore.activeAccount : null;
        var isSenderPriv = !!(active && (active.is_private === true || active.privacy === "private"));

        var trimmed = (targetId || destinationInput || "").trim();
        var lower = trimmed.toLowerCase();
        var isDestPriv = false;
        if (controller.resolvedRecipientKind === "private_foreign") {
            isDestPriv = true;
        } else if (controller.resolvedRecipientKind === "public_foreign") {
            isDestPriv = false;
        } else if (lower.startsWith("private/")) {
            isDestPriv = true;
        } else if (lower.startsWith("public/")) {
            isDestPriv = false;
        } else {
            var clean = trimmed.replace(/^public\//i, "").replace(/^private\//i, "");
            var local = findLocalAccount(clean);
            isDestPriv = (local && (local.is_private === true || local.privacy === "private"));
        }

        if (isSenderPriv) {
            transferMode = isDestPriv ? "priv_to_priv" : "priv_to_pub";
        } else {
            transferMode = isDestPriv ? "pub_to_priv" : "pub_to_pub";
        }
    }

    function findLocalAccount(rawId) {
        if (!accountStore || !Array.isArray(accountStore.accounts))
            return null;
        for (var i = 0; i < accountStore.accounts.length; i++) {
            var acc = accountStore.accounts[i];
            if (acc && acc.account_id === rawId) {
                return acc;
            }
        }
        return null;
    }

    function resolveClientSide(input) {
        var trimmed = (input || "").trim();
        if (!trimmed)
            return null;

        var lower = trimmed.toLowerCase();
        var isExplicitPriv = lower.startsWith("private/");
        var isExplicitPub = lower.startsWith("public/");

        if (isExplicitPriv || isExplicitPub) {
            var rawId = trimmed.substring(isExplicitPriv ? 8 : 7).trim();
            var matched = findLocalAccount(rawId);
            var label = matched ? (matched.label || "") : "";
            return {
                account_id: rawId,
                canonical_address: isExplicitPriv ? ("Private/" + rawId) : ("Public/" + rawId),
                privacy: isExplicitPriv ? "private" : "public",
                label: label
            };
        }

        // Check if raw Base58 address (42 to 45 chars)
        if (/^[1-9A-HJ-NP-Za-km-z]{42,45}$/.test(trimmed)) {
            var matchedB58 = findLocalAccount(trimmed);
            var isPriv = matchedB58 ? (matchedB58.is_private === true || matchedB58.privacy === "private") : false;
            var labelB58 = matchedB58 ? (matchedB58.label || "") : "";
            return {
                account_id: trimmed,
                canonical_address: isPriv ? ("Private/" + trimmed) : ("Public/" + trimmed),
                privacy: isPriv ? "private" : "public",
                label: labelB58
            };
        }

        return null;
    }

    function applyResolution(res) {
        if (!res || !res.account_id)
            return;
        controller.lnsStatus = "resolved";
        controller.resolvedTargetId = res.account_id;
        controller.resolvedRecipientKind = res.recipient_kind || "";
        if (res.recipient_kind === "public_foreign" || res.recipient_kind === "private_foreign") {
            controller.resolvedSubmitTarget = controller.destinationInput.trim();
        } else {
            controller.resolvedSubmitTarget = "";
        }

        var active = accountStore ? accountStore.activeAccount : null;
        var isSenderPriv = !!(active && (active.is_private === true || active.privacy === "private"));

        var isDestPriv = false;
        if (res.canonical_address && res.canonical_address.toLowerCase().startsWith("private/")) {
            isDestPriv = true;
        } else if (res.canonical_address && res.canonical_address.toLowerCase().startsWith("public/")) {
            isDestPriv = false;
        } else {
            isDestPriv = (res.privacy === "private");
        }

        if (isSenderPriv) {
            controller.transferMode = isDestPriv ? "priv_to_priv" : "priv_to_pub";
        } else {
            controller.transferMode = isDestPriv ? "pub_to_priv" : "pub_to_pub";
        }

        if (res.label && res.label.trim().length > 0) {
            controller.lnsMessage = res.label.trim();
        } else if (destinationInput.trim().endsWith(".lez")) {
            controller.lnsMessage = destinationInput.trim();
        } else {
            controller.lnsMessage = "";
        }
    }

    function executeResolution() {
        var input = destinationInput.trim();
        if (input.length === 0) {
            lnsStatus = "idle";
            lnsMessage = "";
            resolvedTargetId = "";
            updateDefaultMode();
            return;
        }

        // 1. Immediate client-side resolution for explicit prefixes & raw Base58
        var clientRes = resolveClientSide(input);
        if (clientRes) {
            applyResolution(clientRes);
        }

        // 2. Query backend facade (resolveAccount or fallback to resolveName for .lez)
        bridge.invoke("resolveAccount", [input], function (res) {
            if (res && res.ok && res.account_id) {
                applyResolution(res);
            } else if (res && res.error && res.error.indexOf("Method not found") !== -1) {
                // Backend lacks resolveAccount (older binary)
                if (input.endsWith(".lez")) {
                    bridge.invoke("resolveName", [bridge.activeSessionId, input], function (resName) {
                        if (resName && resName.ok && resName.account_id) {
                            applyResolution({
                                account_id: resName.account_id,
                                canonical_address: "Public/" + resName.account_id,
                                privacy: "public",
                                label: input
                            });
                        } else {
                            controller.lnsStatus = "invalid";
                            controller.resolvedTargetId = "";
                            controller.resolvedSubmitTarget = "";
                            controller.resolvedRecipientKind = "";
                            controller.lnsMessage = resName && resName.error ? resName.error : "Domain not found";
                            updateDefaultMode();
                        }
                    });
                } else if (!clientRes) {
                    controller.lnsStatus = "invalid";
                    controller.resolvedTargetId = "";
                    controller.resolvedSubmitTarget = "";
                    controller.resolvedRecipientKind = "";
                    controller.lnsMessage = "Invalid recipient";
                    updateDefaultMode();
                }
            } else if (input.endsWith(".lez")) {
                controller.lnsStatus = "invalid";
                controller.resolvedTargetId = "";
                controller.resolvedSubmitTarget = "";
                controller.resolvedRecipientKind = "";
                controller.lnsMessage = res && res.error ? res.error : "Domain not found";
                updateDefaultMode();
            } else if (!clientRes) {
                controller.lnsStatus = "invalid";
                controller.resolvedTargetId = "";
                controller.resolvedSubmitTarget = "";
                controller.resolvedRecipientKind = "";
                controller.lnsMessage = res && res.error ? res.error : "Invalid recipient";
                updateDefaultMode();
            }
        });
    }

    function setMaxAmount() {
        var active = accountStore.activeAccount;
        if (!active)
            return;

        if (selectedAsset === "token" && selectedToken) {
            var tokBal = parseFloat(selectedToken.formatted_balance ? selectedToken.formatted_balance.replace(/,/g, "") : "0") || 0;
            amountInput = tokBal > 0 ? Math.floor(tokBal).toString() : "0";
        } else {
            var isSenderPriv = (transferMode === "priv_to_pub" || transferMode === "priv_to_priv");
            var poolBalStr = isSenderPriv ? accountStore.activeShieldedBalance : accountStore.activePublicBalance;
            var bal = parseFloat(poolBalStr ? String(poolBalStr).replace(/,/g, "") : "0") || 0;
            var gasInfo = gasCalc.calculateTransferGas(transferMode, false);
            var feeReserve = isSenderPriv ? Math.ceil(gasInfo.atomicFee * 1.65) : gasInfo.atomicFee;
            var spendable = Math.max(0, bal - feeReserve);
            amountInput = spendable > 0 ? Math.floor(spendable).toString() : "0";
        }
    }

    function validate(): var {
        var active = accountStore.activeAccount;
        if (!active) {
            return {
                valid: false,
                message: "No active account"
            };
        }

        var cleanAmtStr = String(amountInput || "").replace(/,/g, "").trim();
        var amt = parseFloat(cleanAmtStr);
        if (isNaN(amt) || amt <= 0) {
            return {
                valid: false,
                message: "Enter an amount > 0"
            };
        }

        if (selectedAsset === "token") {
            if (!selectedToken) {
                return {
                    valid: false,
                    message: "Select a token holding"
                };
            }
            var tokBal = parseFloat(selectedToken.formatted_balance ? selectedToken.formatted_balance.replace(/,/g, "") : "0") || 0;
            if (amt > tokBal) {
                return {
                    valid: false,
                    message: "Insufficient " + selectedToken.symbol + " balance"
                };
            }
        } else {
            var isSenderPriv = (transferMode === "priv_to_pub" || transferMode === "priv_to_priv");
            var poolBalStr = isSenderPriv ? accountStore.activeShieldedBalance : accountStore.activePublicBalance;
            var poolBal = parseFloat(poolBalStr ? String(poolBalStr).replace(/,/g, "") : "0") || 0;
            if (amt > poolBal) {
                return {
                    valid: false,
                    message: "Insufficient " + (isSenderPriv ? "shielded" : "public") + " balance"
                };
            }
        }

        var dest = resolvedTargetId.length > 0 ? resolvedTargetId : destinationInput.trim();
        if (dest.length === 0) {
            return {
                valid: false,
                message: "Recipient is required"
            };
        }

        var cleanDestId = dest.replace(/^public\//i, "").replace(/^private\//i, "");
        var isSenderPrivMode = (transferMode === "priv_to_pub" || transferMode === "priv_to_priv");
        var isDestPrivMode = (transferMode === "pub_to_priv" || transferMode === "priv_to_priv");
        if (cleanDestId === active.account_id && isSenderPrivMode === isDestPrivMode) {
            return {
                valid: false,
                message: "Cannot send to the same account"
            };
        }

        if (selectedAsset !== "token" && isDestPrivMode && !isSenderPrivMode) {
            var senderBal = parseFloat(accountStore.activePublicBalance ? String(accountStore.activePublicBalance).replace(/,/g, "") : "0") || 0;
            var shieldFee = gasCalc.calculateTransferGas("pub_to_priv", false).atomicFee;
            if (senderBal < amt + shieldFee) {
                return {
                    valid: false,
                    message: "Insufficient balance for amount + shield fee (" + shieldFee.toLocaleString() + " LGO)"
                };
            }
        }

        if (selectedAsset === "token" && resolvedRecipientKind === "private_foreign") {
            return {
                valid: false,
                message: "Private keys supported for native LEZ only"
            };
        }

        if (destinationInput.trim().endsWith(".lez") && lnsStatus !== "resolved") {
            return {
                valid: false,
                message: "Unverified .lez domain"
            };
        }

        return {
            valid: true,
            destination: dest,
            amount: amt
        };
    }

    function submitTransfer() {
        var check = validate();
        if (!check.valid) {
            transferFailed(check.message);
            return;
        }

        if (controller.isSubmitting)
            return;
        controller.isSubmitting = true;

        var active = accountStore.activeAccount;
        var fromAcc = active ? active.account_id : "";
        var dest = check.destination;

        executeProposal(fromAcc, dest, check.amount, false);
    }

    Timer {
        id: proposalStatusTimer
        interval: 500
        repeat: false
        property var callback: null
        onTriggered: {
            if (callback)
                callback();
        }
    }

    function executeProposal(fromAcc, dest, amt, isRetry) {
        bridge.ensureActiveSession(function (sessRes) {
            var sessId = (sessRes && sessRes.session_id) ? sessRes.session_id : bridge.activeSessionId;

            if (!sessId || sessId.length === 0) {
                // Direct connect fallback
                bridge.invoke("connectDApp", ["internal_wallet_ui", 1], function (connRes) {
                    if (connRes && connRes.ok && connRes.session_id) {
                        bridge.activeSessionId = connRes.session_id;
                        proceedProposalWithSession(connRes.session_id, fromAcc, dest, amt, isRetry);
                    } else {
                        controller.isSubmitting = false;
                        var errStr = (connRes && connRes.error) ? String(connRes.error) : "";
                        if (errStr.indexOf("WalletLocked") !== -1 || errStr.indexOf("locked") !== -1) {
                            controller.transferFailed("Vault locked. Unlock to continue.");
                            controller.requestUnlock();
                        } else {
                            controller.transferFailed("Session error: " + (errStr || "unknown"));
                        }
                    }
                });
                return;
            }

            proceedProposalWithSession(sessId, fromAcc, dest, amt, isRetry);
        });
    }

    function proceedProposalWithSession(sessId, fromAcc, dest, amt, isRetry) {
        var cleanFrom = fromAcc.replace(/^public\//i, "").replace(/^private\//i, "");
        var cleanDest = dest.replace(/^public\//i, "").replace(/^private\//i, "");

        var isSenderPriv = (transferMode === "priv_to_pub" || transferMode === "priv_to_priv");
        var targetFrom = isSenderPriv ? ("Private/" + cleanFrom) : ("Public/" + cleanFrom);

        var rawInput = controller.destinationInput.trim();
        var isForeignMaterial = (controller.resolvedSubmitTarget.length > 0) || rawInput.indexOf(":") !== -1 || rawInput.indexOf("\n") !== -1 || /^(?:0x)?[0-9a-fA-F]{66}$/.test(rawInput) || /^(?:publickey|privatekeys)\//i.test(rawInput) || /^(?:public-key|private-keys):/i.test(rawInput);

        var isDestPriv = (transferMode === "pub_to_priv" || transferMode === "priv_to_priv");
        var targetDest = cleanDest;
        if (selectedAsset !== "token" && isForeignMaterial) {
            targetDest = controller.resolvedSubmitTarget.length > 0 ? controller.resolvedSubmitTarget : rawInput;
        } else if (isDestPriv) {
            targetDest = "Private/" + cleanDest;
        } else if (!cleanDest.endsWith(".lez")) {
            targetDest = "Public/" + cleanDest;
        }

        // Ensure internal session has propose permission on sender account
        bridge.invoke("grantAccountAccess", [sessId, cleanFrom, "propose"], function (grantRes) {
            if (selectedAsset === "token" && selectedToken) {
                // Fungible Token Transfer via Token Program (atomic units)
                var tokenAmountRaw = Math.round(amt).toString();
                var fromHolding = selectedToken.holding_id || cleanFrom;
                var toHolding = cleanDest;
                var defId = selectedToken.definition_id || "Def/LOGO_GOVERNANCE_v1";

                bridge.invoke("proposeTokenTransfer", [sessId, fromHolding, toHolding, defId, tokenAmountRaw], function (res) {
                    handleProposalResponseWithRetry(res, cleanFrom, cleanDest, amt, isRetry);
                });
            } else {
                // Native LEZ Transfer (atomic units)
                var amountRaw = Math.round(amt).toString();

                bridge.invoke("proposeNativeTransfer", [sessId, targetFrom, targetDest, amountRaw], function (res) {
                    handleProposalResponseWithRetry(res, cleanFrom, cleanDest, amt, isRetry);
                });
            }
        });
    }

    function handleProposalResponseWithRetry(res, fromAcc, dest, amt, isRetry) {
        if (res && res.error && (res.error.indexOf("Session") !== -1 || res.error.indexOf("session") !== -1) && !isRetry) {
            console.warn("[TransferController] Session rejected by backend. Resetting session and retrying...", res.error);
            bridge.activeSessionId = "";
            executeProposal(fromAcc, dest, amt, true);
            return;
        }

        handleProposalResponse(res);
    }

    function handleProposalResponse(res) {
        if (res && res.ok && res.request_id) {
            var reqId = res.request_id;
            controller.lastRequestId = reqId;

            // Submit approval for internal wallet transfer execution
            bridge.invoke("submitApprovalDecision", [reqId, 1], function (decRes) {
                var pollAttempts = 0;
                // Private routes invoke real zkVM proving (which can take several minutes on low-end CPUs).
                var isPrivateRoute = (controller.transferMode !== "pub_to_pub");
                var maxAttempts = isPrivateRoute ? 3600 : 240;

                function pollStatus() {
                    bridge.invoke("getRequestStatus", [reqId], function (statusRes) {
                        pollAttempts++;
                        if (statusRes && statusRes.ok) {
                            if (statusRes.status === "submitted" && statusRes.tx_hash) {
                                var finalTx = statusRes.tx_hash;
                                var finalAmt = controller.amountInput;
                                var isDstPriv = (controller.transferMode === "pub_to_priv" || controller.transferMode === "priv_to_priv");
                                var finalDst = controller.resolvedTargetId.length > 0 ? ((isDstPriv ? "Private/" : "Public/") + controller.resolvedTargetId) : controller.destinationInput;
                                controller.isSubmitting = false;
                                controller.lastTxHash = finalTx;
                                controller.transferSuccess(finalTx, finalAmt, finalDst);
                                controller.amountInput = "";
                                controller.destinationInput = "";
                                accountStore.refreshAccounts();
                                accountStore.refreshTokens();
                                return;
                            }
                            if (statusRes.status === "failed") {
                                controller.isSubmitting = false;
                                controller.transferFailed(statusRes.reason || "Execution failed");
                                return;
                            }
                            if (statusRes.status === "rejected") {
                                controller.isSubmitting = false;
                                controller.transferFailed("Transfer rejected");
                                return;
                            }
                        }

                        if (pollAttempts < maxAttempts) {
                            proposalStatusTimer.callback = pollStatus;
                            proposalStatusTimer.restart();
                        } else {
                            controller.isSubmitting = false;
                            controller.transferFailed("Transfer timed out");
                            accountStore.refreshAccounts();
                            accountStore.refreshTokens();
                        }
                    });
                }

                proposalStatusTimer.callback = pollStatus;
                proposalStatusTimer.restart();
            });
        } else {
            controller.isSubmitting = false;
            controller.transferFailed(res && res.error ? res.error : "Submission failed");
        }
    }
}
