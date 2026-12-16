import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Card {
    id: transferCard

    required property var bridge
    required property var accountStore
    property var transferCtrl: null
    property var ledgerViewRef: null

    implicitHeight: Math.max(295, transferBody.implicitHeight + 88)

    property string feedbackMessage: ""
    property bool isSuccessFeedback: false

    function formatConciseError(reason) {
        var msg = String(reason || "Execution failed").trim();
        var match = msg.match(/^[A-Za-z0-9_]+\("([\s\S]*)"\)$/);
        if (match && match[1]) {
            msg = match[1];
        } else {
            msg = msg.replace(/^(SequencerClientError|InvalidArgument|Internal|NameResolutionError|WalletError)\(/, "").replace(/\)$/, "");
        }
        msg = msg.replace(/^"|"$/g, "").replace(/^Refused against the head state:\s*Invalid input:\s*/i, "").replace(/^Invalid input:\s*/i, "").trim();
        return msg.length > 0 ? msg : "Execution failed";
    }

    Timer {
        id: feedbackDismissTimer
        interval: 4000
        repeat: false
        onTriggered: {
            transferCard.feedbackMessage = "";
        }
    }

    title: "Quick Transfer"

    Connections {
        target: transferCtrl
        function onTransferSuccess(txHash, amount, destination) {
            transferCard.isSuccessFeedback = true;
            var shortHash = txHash.length > 20 ? txHash.substring(0, 10) + "..." + txHash.substring(txHash.length - 8) : txHash;
            transferCard.feedbackMessage = "Transfer submitted: " + shortHash;
            feedbackDismissTimer.restart();
            if (transferCard.ledgerViewRef && transferCtrl) {
                var isPriv = transferCtrl.transferMode === "pub_to_priv" || transferCtrl.transferMode === "priv_to_priv";
                var modeLabel = isPriv ? "Shield" : (transferCtrl.transferMode === "priv_to_pub" ? "Unshield" : "Public");
                var cat = (isPriv || transferCtrl.transferMode === "priv_to_pub") ? "Shields" : "Transfers";
                var symbol = transferCtrl.selectedAsset === "token" ? (transferCtrl.selectedToken ? transferCtrl.selectedToken.symbol : "TOKEN") : "";
                var actualAmount = (amount && String(amount).length > 0) ? amount : (transferCtrl.amountInput || "0");
                var formattedOutAmount = symbol.length > 0 ? ("-" + actualAmount + " " + symbol) : ("-" + actualAmount);
                var formattedInAmount = symbol.length > 0 ? ("+" + actualAmount + " " + symbol) : ("+" + actualAmount);
                var senderId = (accountStore && accountStore.activeAccount) ? accountStore.activeAccount.account_id : "";
                var destTarget = (destination && String(destination).length > 0) ? destination : (transferCtrl.destinationInput || "Recipient");
                var isToken = transferCtrl.selectedAsset === "token";
                var gasInfo = transferCtrl.calculateGas ? transferCtrl.calculateGas(transferCtrl.transferMode, isToken) : null;
                var gasFeeStr = gasInfo ? gasInfo.displayStr : "2,968";
                var gasLimitStr = gasInfo ? gasInfo.gasLimitFormatted : "10,000,000";

                var senderIsPriv = transferCtrl.transferMode === "priv_to_pub" || transferCtrl.transferMode === "priv_to_priv";
                var isDestPriv = transferCtrl.transferMode === "pub_to_priv" || transferCtrl.transferMode === "priv_to_priv";
                var cleanDestId = destTarget.replace(/^Private\//i, "").replace(/^Public\//i, "");
                var pureRoute = (senderIsPriv ? "Private" : "Public") + " ➝ " + (isDestPriv ? "Private" : "Public");

                // 1. Record Pending Outbound Activity on Sender Account (verified O(1) via txHash)
                transferCard.ledgerViewRef.addActivity(destTarget, modeLabel, cat, formattedOutAmount, isPriv ? "Zero-Knowledge Transfer" : "Public Transfer", false, txHash, gasFeeStr, "Pending", pureRoute, senderId, gasLimitStr, senderId, destTarget);

                // 2. If Intra-Wallet, also record Pending Inbound Activity using the same txHash
                if (accountStore && accountStore.accounts) {
                    for (var a = 0; a < accountStore.accounts.length; a++) {
                        var rAcc = accountStore.accounts[a];
                        if (rAcc.account_id === cleanDestId && rAcc.account_id !== senderId) {
                            var recStatus = isDestPriv ? "Shield" : "Deposit";
                            var recCat = isDestPriv ? "Shields" : "Transfers";
                            var recDetail = isDestPriv ? "Zero-Knowledge Inbound Transfer" : "Inbound Transfer";
                            transferCard.ledgerViewRef.addActivity(senderId, recStatus, recCat, formattedInAmount, recDetail, true, txHash, "0 (Paid by Sender)", "Pending", pureRoute, rAcc.account_id, "0", senderId, rAcc.account_id);
                            break;
                        }
                    }
                }
            }
            if (accountStore) {
                accountStore.refreshAccounts();
                accountStore.refreshTokens();
            }
        }
        function onTransferFailed(reason) {
            transferCard.isSuccessFeedback = false;
            transferCard.feedbackMessage = "Transfer failed: " + transferCard.formatConciseError(reason);
            feedbackDismissTimer.restart();
        }
        function onRequestUnlock() {
            transferCard.openUnlockModal();
        }
    }

    ColumnLayout {
        id: transferBody
        anchors.fill: parent
        spacing: 8

        // BODY: Asset, Recipient & Amount Inputs

        // Asset Selector (Native vs Token Program)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "Asset:"
                color: theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
            }

            SegmentedBar {
                TabButton {
                    text: "Native LEZ"
                    isActive: !transferCtrl || transferCtrl.selectedAsset === "native"
                    onClicked: {
                        if (transferCtrl)
                            transferCtrl.selectedAsset = "native";
                    }
                }

                TabButton {
                    text: "Tokens"
                    isActive: transferCtrl && transferCtrl.selectedAsset === "token"
                    onClicked: {
                        if (transferCtrl) {
                            transferCtrl.selectedAsset = "token";
                            if (!transferCtrl.selectedToken && accountStore.tokens && accountStore.tokens.length > 0) {
                                transferCtrl.selectedToken = accountStore.tokens[0];
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }

        // Token Holding Selector (Visible when Asset == Token)
        RowLayout {
            visible: transferCtrl && transferCtrl.selectedAsset === "token"
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "Holding:"
                color: theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
            }

            Repeater {
                model: accountStore.tokens || []
                delegate: Text {
                    readonly property bool isSel: !!(transferCtrl && transferCtrl.selectedToken && transferCtrl.selectedToken.holding_id === modelData.holding_id)
                    text: modelData.symbol + " (" + (modelData.formatted_balance || "0") + ")"
                    color: isSel ? theme.textPrimary : (tokMouse.containsMouse ? theme.textPrimary : theme.textSecondary)
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    font.weight: isSel ? theme.weightBold : theme.weightMedium

                    MouseArea {
                        id: tokMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (transferCtrl)
                                transferCtrl.selectedToken = modelData;
                        }
                    }
                }
            }

            Text {
                visible: !accountStore.tokens || accountStore.tokens.length === 0
                text: "No token holdings registered."
                color: theme.accentOrange
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
            }
        }

        // Recipient Field with LNS Resolution Status
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            TextField {
                id: destField
                Layout.fillWidth: true
                placeholder: "Address, .lez name, public key (new wallet), or npk:vpk..."
                text: transferCtrl ? transferCtrl.destinationInput : ""
                onTextChanged: {
                    if (transferCtrl && transferCtrl.destinationInput !== text) {
                        transferCtrl.destinationInput = text;
                    }
                }
            }

            Connections {
                target: transferCtrl
                function onDestinationInputChanged() {
                    if (destField.text !== (transferCtrl ? transferCtrl.destinationInput : "")) {
                        destField.text = transferCtrl ? transferCtrl.destinationInput : "";
                    }
                }
            }

            // Real-Time LNS / Account Validation Typographic Text
            RowLayout {
                visible: transferCtrl && transferCtrl.lnsStatus !== "idle" && (transferCtrl.lnsStatus !== "resolved" || transferCtrl.lnsMessage.length > 0)
                spacing: 6

                Text {
                    text: {
                        if (!transferCtrl)
                            return "";
                        if (transferCtrl.lnsStatus === "resolving")
                            return transferCtrl.destinationInput.endsWith(".lez") ? "RESOLVING LNS..." : "RESOLVING ADDRESS...";
                        if (transferCtrl.lnsStatus === "resolved")
                            return "RESOLVED";
                        if (transferCtrl.lnsStatus === "invalid")
                            return transferCtrl.destinationInput.endsWith(".lez") ? "INVALID DOMAIN" : "INVALID ADDRESS";
                        return "";
                    }
                    color: {
                        if (!transferCtrl)
                            return theme.textMuted;
                        if (transferCtrl.lnsStatus === "resolving")
                            return theme.accentOrange;
                        if (transferCtrl.lnsStatus === "resolved")
                            return theme.statusSuccess;
                        return theme.statusDanger;
                    }
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }

                Text {
                    text: transferCtrl ? transferCtrl.lnsMessage : ""
                    color: transferCtrl && transferCtrl.lnsStatus === "invalid" ? theme.statusDanger : theme.textSecondary
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeSmall
                    elide: Text.ElideRight
                }
            }
        }

        // Amount and Max Button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TextField {
                id: amtField
                Layout.fillWidth: true
                placeholder: "Amount: 0"
                text: transferCtrl ? transferCtrl.amountInput : ""

                onTextEdited: {
                    var raw = text.replace(/[^0-9.]/g, "");
                    var parts = raw.split(".");
                    var formattedInt = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
                    var formatted = parts.length > 1 ? (formattedInt + "." + parts.slice(1).join("")) : formattedInt;
                    if (formatted !== text) {
                        var cp = cursorPosition;
                        var diff = formatted.length - text.length;
                        text = formatted;
                        cursorPosition = Math.max(0, cp + diff);
                    }
                    if (transferCtrl) {
                        transferCtrl.amountInput = formatted;
                    }
                }
            }

            Connections {
                target: transferCtrl
                function onAmountInputChanged() {
                    if (amtField.text !== (transferCtrl ? transferCtrl.amountInput : "")) {
                        amtField.text = transferCtrl ? transferCtrl.amountInput : "";
                    }
                }
            }

            Button {
                text: "Max"
                isCompact: true
                onClicked: {
                    if (transferCtrl) {
                        transferCtrl.setMaxAmount();
                    }
                }
            }
        }

        // Automatic Route Indicator
        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: "Route:"
                color: theme.textPrimary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeTiny
                font.weight: Font.Medium
            }

            RowLayout {
                spacing: 4

                Text {
                    text: (transferCtrl && (transferCtrl.transferMode === "priv_to_pub" || transferCtrl.transferMode === "priv_to_priv")) ? "Shield" : "Public"
                    color: (transferCtrl && (transferCtrl.transferMode === "priv_to_pub" || transferCtrl.transferMode === "priv_to_priv")) ? theme.statusShielded : theme.statusPublic
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }

                Text {
                    text: "➝"
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }

                Text {
                    text: (transferCtrl && (transferCtrl.transferMode === "pub_to_priv" || transferCtrl.transferMode === "priv_to_priv")) ? "Shield" : "Public"
                    color: (transferCtrl && (transferCtrl.transferMode === "pub_to_priv" || transferCtrl.transferMode === "priv_to_priv")) ? theme.statusShielded : theme.statusPublic
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }
            }
        }

        // FLEXIBLE EXPANDING SPACER
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // Status / Feedback Banner (Auto-dismissing)
        Text {
            visible: transferCard.feedbackMessage.length > 0
            text: transferCard.feedbackMessage
            color: transferCard.isSuccessFeedback ? theme.statusSuccess : theme.statusDanger
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.bottomMargin: 2
        }

        // Submit Action Button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            // Submit Action Button
            Button {
                text: (transferCtrl && transferCtrl.isSubmitting) ? "Submitting..." : "Send Transfer"
                isPrimary: true
                isCompact: true
                customHeight: 34
                Layout.alignment: Qt.AlignVCenter
                enabled: !transferCtrl || (!transferCtrl.isSubmitting)
                onClicked: {
                    if (transferCtrl) {
                        transferCard.feedbackMessage = "";
                        transferCtrl.submitTransfer();
                    }
                }
            }
        }
    }
}
