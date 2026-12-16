import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Rectangle {
    id: navCard

    required property var bridge
    required property var accountStore
    required property var nftStore
    property string activeView: "wallet" // "wallet" | "nfts"
    property bool isHorizontal: false

    signal selectView(string viewName)
    signal openProfileModal

    implicitWidth: isHorizontal ? 400 : 148
    implicitHeight: isHorizontal ? 54 : Math.max(295, verticalCol.implicitHeight + 24)
    radius: theme.radiusCard
    color: theme.bgSurface
    border.color: "transparent"
    border.width: 0

    Theme {
        id: theme
    }

    readonly property int pendingNftCount: (nftStore && nftStore.pendingCredits) ? nftStore.pendingCredits.length : 0
    readonly property int ownedNftCount: (nftStore && nftStore.nfts) ? nftStore.nfts.length : 0
    readonly property color accountStatusColor: bridge.isLocked ? theme.accentOrange : ((!accountStore.isReady || accountStore.isLoading) ? theme.accentYellow : theme.statusSuccess)
    readonly property string accountDisplayName: bridge.isLocked ? "Vault Locked" : (!accountStore.activeAccount ? "Syncing..." : accountStore.activeAccountName)
    readonly property string accountStatusWord: {
        if (bridge.isLocked)
            return "Locked";
        if (!accountStore.activeAccount)
            return "Syncing...";
        return accountStore.activeAccount.is_private ? "Shielded" : "Public";
    }

    // VERTICAL ROW-1 BENTO NAV CARD (Desktop >= 920px)
    ColumnLayout {
        id: verticalCol
        visible: !navCard.isHorizontal
        anchors.fill: parent
        anchors.margins: 12
        spacing: 0

        ColumnLayout {
            id: navListCol
            Layout.fillWidth: true
            spacing: 0

            // Wallet Page Button
            Rectangle {
                id: walletNavBtn
                readonly property bool isSelected: navCard.activeView === "wallet"
                Layout.fillWidth: true
                implicitHeight: 40
                color: "transparent"

                Rectangle {
                    visible: walletNavBtn.isSelected
                    width: 3
                    height: 18
                    radius: 1.5
                    color: theme.borderActive
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Wallet"
                    color: (walletNavBtn.isSelected || walletNavMouse.containsMouse) ? theme.textPrimary : theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeBody
                    font.weight: walletNavBtn.isSelected ? theme.weightBold : theme.weightMedium
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: walletNavMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: navCard.selectView("wallet")
                }
            }

            // Horizontal Line Divider (flush, zero gap)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: theme.borderSubtle
            }

            // NFTs Page Button
            Rectangle {
                id: nftNavBtn
                readonly property bool isSelected: navCard.activeView === "nfts"
                Layout.fillWidth: true
                implicitHeight: 40
                color: "transparent"

                Rectangle {
                    visible: nftNavBtn.isSelected
                    width: 3
                    height: 18
                    radius: 1.5
                    color: theme.borderActive
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 8
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: "NFTs"
                        color: (nftNavBtn.isSelected || nftNavMouse.containsMouse) ? theme.textPrimary : theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeBody
                        font.weight: nftNavBtn.isSelected ? theme.weightBold : theme.weightMedium
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: navCard.pendingNftCount > 0 || navCard.ownedNftCount > 0
                        implicitWidth: nftBadgeText.implicitWidth + 10
                        implicitHeight: 18
                        radius: 9
                        color: navCard.pendingNftCount > 0 ? Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.22) : theme.bgInsetTrough

                        Text {
                            id: nftBadgeText
                            anchors.centerIn: parent
                            text: navCard.pendingNftCount > 0 ? (navCard.pendingNftCount + "!") : String(navCard.ownedNftCount)
                            color: navCard.pendingNftCount > 0 ? theme.accentOrange : theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.Bold
                        }
                    }
                }

                MouseArea {
                    id: nftNavMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: navCard.selectView("nfts")
                }
            }
        }

        // Expanding Middle Spacer
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // Bottom Horizontal Divider
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        // Compact Account Profile Row (Single Avatar + Username + Status -> ProfileModal)
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 8
            implicitHeight: 44
            radius: theme.radiusSmall
            color: "transparent"

            RowLayout {
                anchors.fill: parent
                spacing: 8

                Rectangle {
                    id: avatarCircle
                    Layout.alignment: Qt.AlignVCenter
                    width: 34
                    height: 34
                    radius: 17
                    color: theme.bgSurfaceElevated
                    border.color: profileFooterMouse.containsMouse ? theme.borderActive : theme.borderCard
                    border.width: 1.5

                    Text {
                        anchors.centerIn: parent
                        text: accountStore.activeAccountInitial
                        font.family: theme.fontFamily
                        font.weight: theme.weightBold
                        font.pixelSize: theme.fontSizeSmall
                        color: theme.textPrimary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: navCard.accountDisplayName
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        font.weight: theme.weightBold
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            color: navCard.accountStatusColor
                        }

                        Text {
                            Layout.fillWidth: true
                            text: navCard.accountStatusWord
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            MouseArea {
                id: profileFooterMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: navCard.openProfileModal()
            }
        }
    }

    // HORIZONTAL COMPACT NAV BAR (Narrow Viewport < 920px)
    RowLayout {
        id: horizontalRow
        visible: navCard.isHorizontal
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        Rectangle {
            id: horizWalletBtn
            readonly property bool isSelected: navCard.activeView === "wallet"
            implicitWidth: horizWalletLbl.implicitWidth + 20
            implicitHeight: 32
            color: "transparent"

            Text {
                id: horizWalletLbl
                anchors.centerIn: parent
                text: "Wallet"
                color: (horizWalletBtn.isSelected || horizWalletMouse.containsMouse) ? theme.textPrimary : theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                font.weight: horizWalletBtn.isSelected ? theme.weightBold : theme.weightMedium
            }

            Rectangle {
                visible: horizWalletBtn.isSelected
                width: 24
                height: 2
                radius: 1
                color: theme.borderActive
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
            }

            MouseArea {
                id: horizWalletMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: navCard.selectView("wallet")
            }
        }

        Rectangle {
            implicitWidth: 1
            implicitHeight: 20
            color: theme.borderSubtle
        }

        Rectangle {
            id: horizNftBtn
            readonly property bool isSelected: navCard.activeView === "nfts"
            implicitWidth: horizNftLbl.implicitWidth + 20
            implicitHeight: 32
            color: "transparent"

            Text {
                id: horizNftLbl
                anchors.centerIn: parent
                text: navCard.pendingNftCount > 0 ? ("NFTs • " + navCard.pendingNftCount) : (navCard.ownedNftCount > 0 ? ("NFTs (" + navCard.ownedNftCount + ")") : "NFTs")
                color: (horizNftBtn.isSelected || horizNftMouse.containsMouse) ? theme.textPrimary : theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                font.weight: horizNftBtn.isSelected ? theme.weightBold : theme.weightMedium
            }

            Rectangle {
                visible: horizNftBtn.isSelected
                width: 24
                height: 2
                radius: 1
                color: theme.borderActive
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
            }

            MouseArea {
                id: horizNftMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: navCard.selectView("nfts")
            }
        }

        Item {
            Layout.fillWidth: true
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            spacing: 1

            Text {
                Layout.alignment: Qt.AlignRight
                Layout.maximumWidth: 130
                text: navCard.accountDisplayName
                color: theme.textPrimary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                font.weight: theme.weightBold
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 4

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: navCard.accountStatusColor
                }

                Text {
                    text: navCard.accountStatusWord
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                }
            }
        }

        Rectangle {
            width: 34
            height: 34
            radius: 17
            color: theme.bgSurface
            border.color: horizAvatarMouse.containsMouse ? theme.borderActive : theme.borderCard
            border.width: 1.5

            Text {
                anchors.centerIn: parent
                text: accountStore.activeAccountInitial
                font.family: theme.fontFamily
                font.weight: theme.weightBold
                font.pixelSize: theme.fontSizeSmall
                color: theme.textPrimary
            }

            MouseArea {
                id: horizAvatarMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: navCard.openProfileModal()
            }
        }
    }
}
