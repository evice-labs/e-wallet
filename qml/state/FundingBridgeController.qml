import QtQuick

Item {
    id: ctrl

    required property var bridge
    required property var accountStore

    property string nodeUrl: "http://127.0.0.1:8080"
    property bool nodeOnline: false
    property bool isMining: false
    property int claimableTickets: 0
    property string unbridgedRawBalance: "0"
    property string unbridgedL1Tokens: "0 LOGOS"
    property string statusMessage: ""
    property bool isSuccessStatus: true
    property bool isDepositing: false
    property bool _isCheckingStatus: false

    readonly property bool hasUnbridgedTokens: {
        var cleaned = String(unbridgedRawBalance).replace(/,/g, "");
        var num = parseFloat(cleaned);
        return (!isNaN(num) && num > 0) || claimableTickets > 0;
    }

    signal depositSuccess(string amount, string txHash, string channelId, string depositOpId, string receiptAccountId)
    signal depositFailed(string reason)

    Component.onCompleted: {
        if (bridge.isInitialized && !bridge.isLocked) {
            ctrl.checkPowStatus();
        }
    }

    Connections {
        target: bridge
        function onWalletStateChanged() {
            if (bridge.isInitialized && !bridge.isLocked) {
                ctrl.checkPowStatus();
            } else {
                ctrl._isCheckingStatus = false;
                ctrl.nodeOnline = false;
                ctrl.isMining = false;
                ctrl.claimableTickets = 0;
                ctrl.unbridgedRawBalance = "0";
                ctrl.unbridgedL1Tokens = "0 LOGOS";
            }
        }
    }

    Connections {
        target: Qt.application
        function onStateChanged() {
            if (Qt.application.state === Qt.ApplicationActive && bridge.isInitialized && !bridge.isLocked) {
                ctrl.checkPowStatus();
            }
        }
    }

    Connections {
        target: accountStore
        function onActiveAccountChanged() {
            var activeAcc = accountStore.activeAccount;
            if (activeAcc && (activeAcc.is_private === true || activeAcc.privacy === "private") && ctrl.isMining) {
                ctrl.stopMining();
                ctrl.statusMessage = "Mining stopped (Public account only)";
                ctrl.isSuccessStatus = false;
            }
        }
    }

    Timer {
        id: statusDismissTimer
        interval: 4000
        repeat: false
        onTriggered: {
            ctrl.statusMessage = "";
        }
    }

    onStatusMessageChanged: {
        if (!ctrl.isDepositing && ctrl.statusMessage.length > 0) {
            statusDismissTimer.restart();
        }
    }

    onIsDepositingChanged: {
        if (!ctrl.isDepositing && ctrl.statusMessage.length > 0) {
            statusDismissTimer.restart();
        }
    }

    // Only sync while mining is actively running on L1; zero idle polling.
    Timer {
        id: miningSyncTimer
        interval: 10000
        repeat: true
        running: bridge.isInitialized && !bridge.isLocked && ctrl.isMining
        onTriggered: {
            ctrl.checkPowStatus();
        }
    }

    Component.onDestruction: {
        miningSyncTimer.stop();
        statusDismissTimer.stop();
    }

    function applyPowStatus(res) {
        if (!res || !res.ok)
            return;
        if (res.l1_node_url !== undefined && String(res.l1_node_url).length > 0)
            ctrl.nodeUrl = String(res.l1_node_url);
        if (res.node_online !== undefined)
            ctrl.nodeOnline = !!res.node_online;
        if (res.is_mining !== undefined)
            ctrl.isMining = !!res.is_mining;
        if (res.claimable_tickets !== undefined)
            ctrl.claimableTickets = Number(res.claimable_tickets) || 0;

        if (!ctrl.nodeOnline) {
            ctrl.isMining = false;
            ctrl.claimableTickets = 0;
            ctrl.unbridgedRawBalance = "0";
            ctrl.unbridgedL1Tokens = "0 LOGOS";
            return;
        }

        if (res.unbridged_balance !== undefined) {
            ctrl.unbridgedRawBalance = String(res.unbridged_balance);
            var formatted = res.formatted_unbridged_balance ? String(res.formatted_unbridged_balance) : String(res.unbridged_balance);
            var cleanFormatted = formatted.split(".")[0];
            if (accountStore && cleanFormatted.indexOf(",") === -1) {
                cleanFormatted = accountStore.formatThousands(cleanFormatted);
            }
            ctrl.unbridgedL1Tokens = (cleanFormatted || "0") + " LOGOS";
        }
    }

    function checkPowStatus() {
        if (!bridge.isHostAvailable || bridge.isLocked || ctrl._isCheckingStatus)
            return;

        ctrl._isCheckingStatus = true;
        bridge.invoke("getPowStatus", [], function (res) {
            ctrl._isCheckingStatus = false;
            ctrl.applyPowStatus(res);
        });
    }

    function startMining() {
        var activeAcc = accountStore.activeAccount;
        if (activeAcc && (activeAcc.is_private === true || activeAcc.privacy === "private")) {
            ctrl.statusMessage = "Public account required";
            ctrl.isSuccessStatus = false;
            return;
        }

        if (bridge.isLocked) {
            ctrl.statusMessage = "Wallet is locked";
            ctrl.isSuccessStatus = false;
            return;
        }

        if (!ctrl.nodeOnline) {
            ctrl.statusMessage = "L1 node offline";
            ctrl.isSuccessStatus = false;
            return;
        }

        ctrl.statusMessage = "Starting L1 mining...";
        ctrl.isSuccessStatus = true;

        bridge.invoke("startPowMining", [1], function (res) {
            if (res && res.ok) {
                ctrl.applyPowStatus(res);
                ctrl.statusMessage = "L1 mining started";
                ctrl.isSuccessStatus = true;
            } else {
                ctrl.isMining = false;
                ctrl.statusMessage = (res && res.error) ? String(res.error) : "Failed to start mining";
                ctrl.isSuccessStatus = false;
            }
        });
    }

    function stopMining() {
        bridge.invoke("stopPowMining", [], function (res) {
            if (res && res.ok) {
                ctrl.applyPowStatus(res);
                ctrl.statusMessage = "L1 mining stopped";
                ctrl.isSuccessStatus = true;
            } else {
                ctrl.statusMessage = (res && res.error) ? String(res.error) : "Failed to stop mining";
                ctrl.isSuccessStatus = false;
            }
        });
    }

    function depositToLez(callback) {
        if (ctrl.isDepositing)
            return;

        var activeAcc = accountStore.activeAccount;
        if (!activeAcc) {
            ctrl.statusMessage = "No active account";
            ctrl.isSuccessStatus = false;
            if (callback)
                callback({
                    ok: false,
                    error: "No active account"
                });
            return;
        }

        if (activeAcc.is_private === true || activeAcc.privacy === "private") {
            ctrl.statusMessage = "Public account required";
            ctrl.isSuccessStatus = false;
            if (callback)
                callback({
                    ok: false,
                    error: "Private accounts cannot receive transparent L1 bridge deposits"
                });
            return;
        }

        if (bridge.isLocked) {
            ctrl.statusMessage = "Wallet is locked";
            ctrl.isSuccessStatus = false;
            if (callback)
                callback({
                    ok: false,
                    error: "Wallet locked"
                });
            return;
        }

        if (!ctrl.nodeOnline) {
            ctrl.statusMessage = "L1 node offline";
            ctrl.isSuccessStatus = false;
            if (callback)
                callback({
                    ok: false,
                    error: "L1 node offline"
                });
            return;
        }

        var rawClean = String(ctrl.unbridgedRawBalance).replace(/,/g, "").trim();
        var amountVal = parseFloat(rawClean);
        if ((isNaN(amountVal) || amountVal <= 0) && ctrl.claimableTickets <= 0) {
            ctrl.statusMessage = "No L1 balance to bridge";
            ctrl.isSuccessStatus = false;
            if (callback)
                callback({
                    ok: false,
                    error: "Zero L1 balance"
                });
            return;
        }

        ctrl.isDepositing = true;
        ctrl.statusMessage = "Submitting L1 bridge deposit...";
        ctrl.isSuccessStatus = true;

        bridge.invoke("channelDeposit", [activeAcc.account_id, ""], function (res) {
            ctrl.isDepositing = false;
            if (res && res.ok) {
                var txHash = res.tx_hash || "";
                var channelId = res.channel_id || "";
                var depositOpId = res.deposit_op_id || "";
                var receiptAccountId = res.receipt_account_id || "";
                var creditedRaw = res.amount_deposited || "0";
                var creditedFormatted = accountStore ? accountStore.formatThousands(creditedRaw) : String(creditedRaw);
                ctrl.statusMessage = "Bridge submitted (" + creditedFormatted + " LOGOS)";
                ctrl.isSuccessStatus = true;
                accountStore.refreshAccounts();
                ctrl.checkPowStatus();
                ctrl.depositSuccess(creditedFormatted, txHash, channelId, depositOpId, receiptAccountId);
                if (callback)
                    callback(res);
            } else {
                var err = (res && res.error) ? String(res.error) : "ChannelDeposit failed";
                ctrl.statusMessage = err;
                ctrl.isSuccessStatus = false;
                ctrl.depositFailed(err);
                if (callback)
                    callback(res);
            }
        });
    }
}
