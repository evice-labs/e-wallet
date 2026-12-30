import QtQuick
import QtQuick.Layouts
import "../theme"
import "infoContent.js" as InfoContent

Item {
    id: bridgeCard

    required property var bridge
    required property var accountStore
    property var bridgeCtrl: null
    property var ledgerViewRef: null

    signal openInfoModal(var infoData)

    readonly property bool isPrivateActive: accountStore.activeAccount ? (accountStore.activeAccount.is_private === true || accountStore.activeAccount.privacy === "private") : false
    readonly property bool isNodeOnline: bridgeCtrl !== null && bridgeCtrl.nodeOnline
    readonly property bool isBridging: bridgeCtrl !== null && bridgeCtrl.isDepositing
    readonly property bool canMine: bridgeCard.isNodeOnline && !bridgeCard.isPrivateActive && !bridgeCard.isBridging
    readonly property bool canBridge: !bridge.isLocked && accountStore.activeAccount !== null && !bridgeCard.isPrivateActive && bridgeCtrl !== null && bridgeCard.isNodeOnline && bridgeCtrl.hasUnbridgedTokens && !bridgeCard.isBridging

    implicitWidth: 420
    implicitHeight: bridgeCol.implicitHeight

    Theme {
        id: theme
    }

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
        id: bridgeCol
        anchors.fill: parent
        spacing: 12

        // Frameless Section Title
        Text {
            text: "Mining & Bridge"
            color: theme.textPrimary
            font.family: theme.fontFamily
            font.pixelSize: 20
            font.weight: Font.Bold
        }

        // Dual Vivid Solid Surface Cards (Yellow Mining / Orange Bridge)
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            // Card 1: L1 Node & Miner Status
            Rectangle {
                id: miningSurface
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 136
                radius: 12
                color: theme.miningSurface
                border.color: "transparent"
                border.width: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: "L1 NODE & MINER STATUS"
                            color: Qt.rgba(10 / 255, 11 / 255, 14 / 255, 0.62)
                            font.family: theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 18
                            implicitHeight: 18
                            radius: 9
                            color: "transparent"
                            border.color: infoBtnMouse.containsMouse ? "#111318" : Qt.rgba(17 / 255, 19 / 255, 24 / 255, 0.35)
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "i"
                                color: "#111318"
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
                        Layout.fillWidth: true
                        text: {
                            if (!bridgeCard.isNodeOnline)
                                return "L1 NODE OFFLINE";
                            var tickets = bridgeCtrl ? bridgeCtrl.claimableTickets : 0;
                            if (bridgeCtrl && bridgeCtrl.isMining)
                                return tickets > 0 ? ("MINING (" + tickets + " TICKETS)") : "MINING ACTIVE";
                            return tickets > 0 ? ("ONLINE (" + tickets + " TICKETS)") : "ONLINE (IDLE)";
                        }
                        color: "#0A0B0E"
                        font.family: theme.fontFamily
                        font.pixelSize: 19
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    // Compact Bottom-Left Button: Start/Stop Mining
                    Rectangle {
                        id: miningBtn
                        Layout.alignment: Qt.AlignLeft
                        implicitWidth: miningBtnLbl.implicitWidth + 28
                        implicitHeight: 32
                        radius: theme.radiusLarge
                        opacity: 1.0
                        color: {
                            if (bridgeCtrl && bridgeCtrl.isMining)
                                return miningBtnMouse.containsMouse ? "#991B1B" : "#B91C1C";
                            return miningBtnMouse.pressed ? "#0D0D0D" : (miningBtnMouse.containsMouse ? theme.bgSurface : theme.bgCanvas);
                        }
                        border.color: "transparent"
                        border.width: 0

                        Text {
                            id: miningBtnLbl
                            anchors.centerIn: parent
                            text: (bridgeCtrl && bridgeCtrl.isMining) ? "Stop Mining" : (bridgeCard.isPrivateActive ? "Public Only" : "Start Mining")
                            color: bridgeCard.isPrivateActive && !(bridgeCtrl && bridgeCtrl.isMining) ? "#FACC15" : "#FFFFFF"
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: miningBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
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
                                if (bridgeCtrl) {
                                    if (bridgeCtrl.isMining) {
                                        bridgeCtrl.stopMining();
                                    } else {
                                        bridgeCtrl.startMining();
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Card 2: Bridgeable L1 Wallet Balance
            Rectangle {
                id: bridgeSurface
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 136
                radius: 12
                color: theme.bridgeSurface
                border.color: "transparent"
                border.width: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: "L1 BRIDGEABLE BALANCE"
                        color: Qt.rgba(10 / 255, 11 / 255, 14 / 255, 0.62)
                        font.family: theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: bridgeCtrl ? bridgeCtrl.unbridgedL1Tokens : "0 LOGOS"
                        color: "#0A0B0E"
                        font.family: theme.fontFamily
                        font.pixelSize: 19
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    // Compact Bottom-Left Button: Bridge Tokens
                    Rectangle {
                        id: bridgeBtn
                        Layout.alignment: Qt.AlignLeft
                        implicitWidth: bridgeBtnLbl.implicitWidth + 28
                        implicitHeight: 32
                        radius: theme.radiusLarge
                        opacity: 1.0
                        color: bridgeBtnMouse.pressed ? "#0D0D0D" : (bridgeBtnMouse.containsMouse ? theme.bgSurface : theme.bgCanvas)
                        border.color: "transparent"
                        border.width: 0

                        Text {
                            id: bridgeBtnLbl
                            anchors.centerIn: parent
                            text: bridgeCard.isBridging ? "Bridging..." : (bridgeCard.isPrivateActive ? "Public Only" : "Bridge Tokens")
                            color: bridgeCard.isPrivateActive ? "#FACC15" : "#FFFFFF"
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: bridgeBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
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
                                } else if (bridgeCard.canBridge) {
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

        // Status Feedback Readout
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
    }
}
