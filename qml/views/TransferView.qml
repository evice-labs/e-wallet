import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Item {
    id: transferCard

    required property var bridge
    required property var accountStore
    property var transferCtrl: null
    property var ledgerViewRef: null

    signal openReceiveModal
    signal openUnlockModal

    implicitWidth: 420
    implicitHeight: transferSectionCol.implicitHeight

    property string feedbackMessage: ""
    property bool isSuccessFeedback: false

    Theme {
        id: theme
    }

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
        id: transferSectionCol
        anchors.fill: parent
        spacing: 12

        // External Section Title (matches Balance, Mining & Bridge, Testimonials, Transactions)
        Text {
            text: "Transfer"
            color: theme.textPrimary
            font.family: theme.fontFamily
            font.pixelSize: 20
            font.weight: Font.Bold
        }

        // Outlined Card Wrapping Form & Logos Globe
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: Math.max(216, transferOuterRow.implicitHeight + 36)
            radius: 12
            color: "transparent"
            border.color: theme.borderSubtle
            border.width: 1

            RowLayout {
                id: transferOuterRow
                anchors.fill: parent
                anchors.margins: 18
                spacing: 20

                // LEFT: Transfer Form
                ColumnLayout {
                    id: transferCol
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 10

                    // Recipient Field with LNS Resolution Status
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        TextField {
                            id: destField
                            Layout.fillWidth: true
                            useSurfaceFill: true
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

                        // Real-Time LNS / Account Validation Status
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
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // Route Indicator
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        Text {
                            text: "Route:"
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.Medium
                        }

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

                    // Underline Asset Tabs (Native LEZ | Tokens)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        Item {
                            implicitWidth: nativeTabLbl.implicitWidth
                            implicitHeight: 24

                            Text {
                                id: nativeTabLbl
                                anchors.top: parent.top
                                text: "Native LEZ"
                                color: (!transferCtrl || transferCtrl.selectedAsset === "native") ? theme.textPrimary : (nativeTabMouse.containsMouse ? theme.textPrimary : theme.textMuted)
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                font.weight: (!transferCtrl || transferCtrl.selectedAsset === "native") ? Font.Bold : Font.Medium
                            }

                            Rectangle {
                                visible: !transferCtrl || transferCtrl.selectedAsset === "native"
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 2
                                radius: 1
                                color: theme.borderActive
                            }

                            MouseArea {
                                id: nativeTabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (transferCtrl)
                                        transferCtrl.selectedAsset = "native";
                                }
                            }
                        }

                        Item {
                            implicitWidth: tokensTabLbl.implicitWidth
                            implicitHeight: 24

                            Text {
                                id: tokensTabLbl
                                anchors.top: parent.top
                                text: "Tokens"
                                color: (transferCtrl && transferCtrl.selectedAsset === "token") ? theme.textPrimary : (tokensTabMouse.containsMouse ? theme.textPrimary : theme.textMuted)
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                font.weight: (transferCtrl && transferCtrl.selectedAsset === "token") ? Font.Bold : Font.Medium
                            }

                            Rectangle {
                                visible: transferCtrl && transferCtrl.selectedAsset === "token"
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 2
                                radius: 1
                                color: theme.borderActive
                            }

                            MouseArea {
                                id: tokensTabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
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
                        spacing: 10

                        Text {
                            text: "Holding:"
                            color: theme.textMuted
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                        }

                        Repeater {
                            model: accountStore.tokens || []
                            delegate: Text {
                                readonly property bool isSel: !!(transferCtrl && transferCtrl.selectedToken && transferCtrl.selectedToken.holding_id === modelData.holding_id)
                                text: modelData.symbol + " (" + (modelData.formatted_balance || "0") + ")"
                                color: isSel ? theme.textPrimary : (tokMouse.containsMouse ? theme.textPrimary : theme.textSecondary)
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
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
                            font.pixelSize: theme.fontSizeTiny
                        }
                    }

                    // Amount Input + Paired Send (Blue) & Receive (Amber) Action Buttons
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        TextField {
                            id: amtField
                            Layout.fillWidth: true
                            useSurfaceFill: true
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

                        // Primary Blue Send Icon Button (Paper Plane)
                        Rectangle {
                            id: sendBtn
                            readonly property bool isBusy: !!(transferCtrl && transferCtrl.isSubmitting)
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            radius: 18
                            opacity: sendBtn.isBusy ? 0.55 : 1.0
                            color: sendMouse.pressed ? theme.btnPrimaryPressed : (sendMouse.containsMouse ? theme.btnPrimaryHoverTop : theme.btnPrimaryTop)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 100
                                }
                            }

                            Canvas {
                                id: sendIcon
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.reset();
                                    ctx.strokeStyle = "#FFFFFF";
                                    ctx.lineWidth = 1.75;
                                    ctx.lineCap = "round";
                                    ctx.lineJoin = "round";
                                    ctx.beginPath();
                                    ctx.moveTo(14, 2);
                                    ctx.lineTo(7, 9);
                                    ctx.moveTo(14, 2);
                                    ctx.lineTo(9.5, 14);
                                    ctx.lineTo(7, 9);
                                    ctx.lineTo(2, 6.5);
                                    ctx.closePath();
                                    ctx.stroke();
                                }
                            }

                            MouseArea {
                                id: sendMouse
                                anchors.fill: parent
                                hoverEnabled: !sendBtn.isBusy
                                cursorShape: sendBtn.isBusy ? Qt.BusyCursor : Qt.PointingHandCursor
                                onClicked: {
                                    if (!sendBtn.isBusy && transferCtrl) {
                                        transferCard.feedbackMessage = "";
                                        logosGlobe.triggerSendSpin();
                                        transferCtrl.submitTransfer();
                                    }
                                }
                            }
                        }

                        // Amber / Yellow Receive Icon Button (Downward Arrow)
                        Rectangle {
                            id: receiveBtn
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            radius: 18
                            color: receiveMouse.pressed ? theme.accentDarkYellow : (receiveMouse.containsMouse ? "#FACC15" : theme.accentYellow)

                            Behavior on color {
                                ColorAnimation {
                                    duration: 100
                                }
                            }

                            Canvas {
                                id: receiveIcon
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                Component.onCompleted: requestPaint()
                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.reset();
                                    ctx.strokeStyle = "#111318";
                                    ctx.lineWidth = 2.0;
                                    ctx.lineCap = "round";
                                    ctx.lineJoin = "round";
                                    ctx.beginPath();
                                    ctx.moveTo(8, 2.5);
                                    ctx.lineTo(8, 12);
                                    ctx.moveTo(3.5, 8);
                                    ctx.lineTo(8, 12.5);
                                    ctx.lineTo(12.5, 8);
                                    ctx.stroke();
                                }
                            }

                            MouseArea {
                                id: receiveMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: transferCard.openReceiveModal()
                            }
                        }
                    }

                    // Status / Feedback Banner
                    Text {
                        visible: transferCard.feedbackMessage.length > 0
                        text: transferCard.feedbackMessage
                        color: transferCard.isSuccessFeedback ? theme.statusSuccess : theme.statusDanger
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                // RIGHT: Flat 2D Dot-Matrix Logos Globe (diagonal blink wave on Send)
                LogosGlobe {
                    id: logosGlobe
                    visible: transferCard.width >= 430
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Math.min(160, Math.max(120, Math.floor(transferCard.width * 0.28)))
                    Layout.preferredHeight: Layout.preferredWidth
                    activeSpin: !!(transferCtrl && transferCtrl.isSubmitting)
                }
            }
        }
    }
}
