import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"
import "infoContent.js" as InfoContent

Card {
    id: bridgeCard

    required property var bridge
    required property var accountStore
    property var bridgeCtrl: null
    property var ledgerViewRef: null
    property string activeAction: "mining" // "mining" | "bridge"

    signal openInfoModal(var infoData)

    readonly property bool isPrivateActive: accountStore.activeAccount ? (accountStore.activeAccount.is_private === true || accountStore.activeAccount.privacy === "private") : false
    readonly property bool isNodeOnline: bridgeCtrl !== null && bridgeCtrl.nodeOnline
    readonly property bool isBridging: bridgeCtrl !== null && bridgeCtrl.isDepositing

    onIsBridgingChanged: {
        if (!isBridging) {
            bridgeCard.activeAction = "mining";
        }
    }

    implicitHeight: Math.max(196, bridgeBody.implicitHeight + 88)
    title: "EmPoWer Mining & L1 → LEZ Bridge"

    Connections {
        target: bridgeCtrl
        function onDepositSuccess(amount, txHash, channelId, depositOpId, receiptAccountId) {
            if (bridgeCard.ledgerViewRef) {
                var acc = accountStore.activeAccount;
                var label = acc ? (acc.label || acc.account_id) : "Public Account";
                var targetId = acc ? acc.account_id : "";
                var cleanedAmt = String(amount).replace(/,/g, "").trim();
                var formattedAmt = accountStore ? accountStore.formatThousands(cleanedAmt) : cleanedAmt;
                bridgeCard.ledgerViewRef.addActivity(label, "Channel Bridge", "Transfers", "+" + formattedAmt, "L1 → LEZ Deposit (Awaiting L1 Finality)", true, txHash || "L1 Submitted", "L1 Gas", "L1 Submitted", "Logos L1 ➝ LEZ Channel", targetId, "0", "", "", depositOpId || "", receiptAccountId || "");
            }
        }
    }

    ColumnLayout {
        id: bridgeBody
        anchors.fill: parent
        spacing: 10

        // BODY: DUAL METRIC PANELS
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Panel 1: L1 Node & Miner Status
            InsetPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 64

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    RowLayout {
                        width: parent.width
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: "L1 NODE & MINER STATUS"
                            color: theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            id: infoBadge
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 16
                            implicitHeight: 16
                            radius: 8
                            color: "transparent"
                            border.color: infoBtnMouse.containsMouse ? theme.textPrimary : theme.borderCard
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "!"
                                color: infoBtnMouse.containsMouse ? theme.textPrimary : theme.textSecondary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                font.weight: Font.Bold
                            }

                            MouseArea {
                                id: infoBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: bridgeCard.openInfoModal(InfoContent.l1NodeMinerStatus)
                            }
                        }
                    }

                    Text {
                        text: {
                            if (!bridgeCard.isNodeOnline)
                                return "L1 NODE OFFLINE";
                            var tickets = bridgeCtrl ? bridgeCtrl.claimableTickets : 0;
                            if (bridgeCtrl && bridgeCtrl.isMining)
                                return tickets > 0 ? ("MINING (" + tickets + " TICKETS)") : "MINING ACTIVE";
                            return tickets > 0 ? ("ONLINE (" + tickets + " TICKETS)") : "ONLINE (IDLE)";
                        }
                        color: {
                            if (!bridgeCard.isNodeOnline)
                                return theme.textMuted;
                            if (bridgeCtrl && bridgeCtrl.isMining)
                                return theme.statusSuccess;
                            return theme.textPrimary;
                        }
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeBody + 2
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                }
            }

            // Panel 2: Bridgeable L1 Wallet Balance
            InsetPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 64

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        text: "L1 BRIDGEABLE BALANCE"
                        color: theme.accentOrange
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                    }

                    Text {
                        text: bridgeCtrl ? bridgeCtrl.unbridgedL1Tokens : "0 LOGOS"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeBody + 2
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // FLEXIBLE EXPANDING SPACER
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // FOOTER
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                visible: !!(bridgeCtrl && bridgeCtrl.statusMessage.length > 0)
                Layout.fillWidth: true
                text: bridgeCtrl ? bridgeCtrl.statusMessage : ""
                color: (bridgeCtrl && bridgeCtrl.isSuccessStatus) ? theme.statusSuccess : theme.accentOrange
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Item {
                visible: !(bridgeCtrl && bridgeCtrl.statusMessage.length > 0)
                Layout.fillWidth: true
            }

            // Right: Tactile Segmented Pill Console
            SegmentedBar {
                id: actionConsole
                Layout.alignment: Qt.AlignVCenter

                TabButton {
                    id: miningSegment
                    readonly property bool canMine: bridgeCard.isNodeOnline && !bridgeCard.isPrivateActive && !bridgeCard.isBridging
                    customWidth: 112
                    text: (bridgeCtrl && bridgeCtrl.isMining) ? "Stop Mining" : (bridgeCard.isPrivateActive ? "Public Only" : "Start Mining")
                    isActive: !bridgeCard.isBridging && bridgeCard.activeAction === "mining"
                    isDestructive: (bridgeCtrl && bridgeCtrl.isMining) && miningSegment.isActive
                    isMuted: bridgeCard.isPrivateActive && !(bridgeCtrl && bridgeCtrl.isMining)
                    inactiveTextColor: bridgeCard.isPrivateActive ? theme.accentOrange : "transparent"
                    opacity: (bridgeCtrl && bridgeCtrl.isMining) ? 1.0 : (miningSegment.canMine ? 1.0 : 0.35)
                    cursorShape: (bridgeCtrl && bridgeCtrl.isMining) ? Qt.PointingHandCursor : (miningSegment.canMine ? Qt.PointingHandCursor : (bridgeCard.isPrivateActive ? Qt.ForbiddenCursor : Qt.ArrowCursor))
                    onClicked: {
                        if (bridgeCard.isPrivateActive && (!bridgeCtrl || !bridgeCtrl.isMining)) {
                            if (bridgeCtrl) {
                                bridgeCtrl.statusMessage = "Public account required";
                                bridgeCtrl.isSuccessStatus = false;
                            }
                            return;
                        }
                        if (!bridgeCard.isNodeOnline && (!bridgeCtrl || !bridgeCtrl.isMining)) {
                            if (bridgeCtrl) {
                                bridgeCtrl.statusMessage = "L1 node offline";
                                bridgeCtrl.isSuccessStatus = false;
                            }
                            return;
                        }
                        if (bridgeCard.isBridging) {
                            if (bridgeCtrl) {
                                bridgeCtrl.statusMessage = "Bridge in progress";
                                bridgeCtrl.isSuccessStatus = true;
                            }
                            return;
                        }
                        bridgeCard.activeAction = "mining";
                        if (bridgeCtrl) {
                            if (bridgeCtrl.isMining) {
                                bridgeCtrl.stopMining();
                            } else {
                                bridgeCtrl.startMining();
                            }
                        }
                    }
                }

                TabButton {
                    id: bridgeSegment
                    readonly property bool canBridge: !bridge.isLocked && accountStore.activeAccount !== null && !bridgeCard.isPrivateActive && bridgeCtrl !== null && bridgeCard.isNodeOnline && bridgeCtrl.hasUnbridgedTokens && !bridgeCard.isBridging
                    customWidth: 115
                    text: bridgeCard.isBridging ? "Bridging..." : (bridgeCard.isPrivateActive ? "Public Only" : "Bridge Tokens")
                    isActive: bridgeCard.isBridging || bridgeCard.activeAction === "bridge"
                    isMuted: bridgeCard.isPrivateActive
                    inactiveTextColor: bridgeCard.isPrivateActive ? theme.accentOrange : "transparent"
                    opacity: bridgeSegment.isActive ? 1.0 : (bridgeSegment.canBridge ? 1.0 : (bridgeCard.isPrivateActive ? 0.35 : 0.45))
                    cursorShape: bridgeSegment.canBridge ? Qt.PointingHandCursor : (bridgeCard.isPrivateActive ? Qt.ForbiddenCursor : Qt.ArrowCursor)
                    onClicked: {
                        if (bridgeCard.isPrivateActive) {
                            if (bridgeCtrl) {
                                bridgeCtrl.statusMessage = "Public account required";
                                bridgeCtrl.isSuccessStatus = false;
                            }
                        } else if (!bridgeCard.isNodeOnline) {
                            if (bridgeCtrl) {
                                bridgeCtrl.statusMessage = "L1 node offline";
                                bridgeCtrl.isSuccessStatus = false;
                            }
                        } else if (bridgeCard.isBridging) {
                            if (bridgeCtrl) {
                                bridgeCtrl.statusMessage = "Bridge in progress";
                                bridgeCtrl.isSuccessStatus = true;
                            }
                        } else if (bridgeSegment.canBridge) {
                            bridgeCard.activeAction = "bridge";
                            if (bridgeCtrl) {
                                bridgeCtrl.depositToLez();
                            }
                        }
                    }
                }
            }
        }
    }
}
