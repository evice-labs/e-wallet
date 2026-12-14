import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Rectangle {
    id: topBar

    required property var bridge
    required property var accountStore
    required property var nftStore
    property string activeView: "wallet" // "wallet" | "nfts"

    signal selectView(string viewName)
    signal openCreateAccount
    signal openProfileModal

    property bool isCascadeExpanded: frontHoverArea.containsMouse || backHoverArea.containsMouse

    implicitHeight: 54
    radius: theme.radiusCard
    color: theme.bgSurface
    border.color: "transparent"
    border.width: 0

    Theme {
        id: theme
    }

    function getSecondaryAccount() {
        if (!accountStore || !accountStore.accounts || accountStore.accounts.length < 2)
            return null;
        for (var i = 0; i < accountStore.accounts.length; i++) {
            var acc = accountStore.accounts[i];
            if (!accountStore.activeAccount || acc.account_id !== accountStore.activeAccount.account_id) {
                return acc;
            }
        }
        return null;
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 12

        SegmentedBar {
            Layout.alignment: Qt.AlignVCenter

            TabButton {
                text: "Wallet"
                isActive: topBar.activeView === "wallet"
                onClicked: topBar.selectView("wallet")
            }

            TabButton {
                text: {
                    if (topBar.nftStore && topBar.nftStore.pendingCredits && topBar.nftStore.pendingCredits.length > 0)
                        return "NFTs • " + topBar.nftStore.pendingCredits.length + " Pending";
                    if (topBar.nftStore && topBar.nftStore.nfts && topBar.nftStore.nfts.length > 0)
                        return "NFTs (" + topBar.nftStore.nfts.length + ")";
                    return "NFTs";
                }
                isActive: topBar.activeView === "nfts"
                onClicked: topBar.selectView("nfts")
            }
        }

        Item {
            Layout.fillWidth: true
        }

        // Friendly Brief Greeting & Status
        ColumnLayout {
            spacing: 1
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter

            Text {
                Layout.alignment: Qt.AlignRight
                text: {
                    if (bridge.isLocked)
                        return "Vault Locked";
                    if (!accountStore.activeAccount)
                        return "Loading Vault...";
                    return "Hola, " + accountStore.activeAccountName;
                }
                color: theme.textPrimary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeBody
                font.weight: theme.weightBold
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 5

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: bridge.isLocked ? theme.accentOrange : ((!accountStore.isReady || accountStore.isLoading) ? theme.accentYellow : theme.statusSuccess)
                }

                Text {
                    text: {
                        if (bridge.isLocked)
                            return "Vault Locked";
                        if (!accountStore.activeAccount)
                            return "Syncing accounts...";
                        var isPriv = accountStore.activeAccount && accountStore.activeAccount.is_private;
                        var count = (accountStore.accounts && accountStore.accounts.length) || 0;
                        return (isPriv ? "Shielded" : "Public") + (count > 1 ? " • " + count + " Accounts" : (count === 1 ? " • 1 Account" : ""));
                    }
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                }
            }
        }

        // Cascaded Avatar Container
        Item {
            id: cascadedAvatarContainer
            width: topBar.isCascadeExpanded ? 80 : 46
            height: 38
            Layout.preferredWidth: width
            Layout.preferredHeight: height

            Behavior on width {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }

            readonly property var secondaryAcc: topBar.getSecondaryAccount()

            // BACK RECTANGLE: Cascaded secondary action
            Rectangle {
                id: backCascadeItem
                z: 1
                width: 34
                height: 34
                radius: 17
                anchors.verticalCenter: parent.verticalCenter
                x: topBar.isCascadeExpanded ? 42 : 10

                Behavior on x {
                    NumberAnimation {
                        duration: 240
                        easing.type: Easing.OutCubic
                    }
                }

                color: backHoverArea.containsMouse ? theme.bgSurfaceSubtle : theme.bgSurfaceElevated
                border.color: "transparent"
                border.width: 0

                // Secondary Profile Exists -> Show Initial Letter + ⇄ badge
                Item {
                    anchors.fill: parent
                    visible: cascadedAvatarContainer.secondaryAcc !== null

                    Text {
                        anchors.centerIn: parent
                        text: accountStore.getAccountLabel(cascadedAvatarContainer.secondaryAcc).substring(0, 1).toUpperCase()
                        font.family: theme.fontFamily
                        font.weight: theme.weightBold
                        font.pixelSize: theme.fontSizeBody
                        color: theme.statusPublic
                    }

                    Rectangle {
                        width: 12
                        height: 12
                        radius: 6
                        color: theme.statusPublic
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        anchors.bottomMargin: -1
                        anchors.rightMargin: -1

                        Text {
                            anchors.centerIn: parent
                            text: "⇄"
                            font.pixelSize: theme.fontSizeTiny
                            color: theme.textPrimary
                            font.weight: theme.weightBold
                        }
                    }
                }

                // Single Profile -> Show "+" to add new account
                Item {
                    anchors.fill: parent
                    visible: cascadedAvatarContainer.secondaryAcc === null

                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        font.family: theme.fontFamily
                        font.weight: theme.weightBold
                        font.pixelSize: theme.fontSizeSubtitle
                        color: backHoverArea.containsMouse ? theme.textPrimary : theme.textMuted
                    }
                }

                MouseArea {
                    id: backHoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (cascadedAvatarContainer.secondaryAcc) {
                            accountStore.selectAccount(cascadedAvatarContainer.secondaryAcc);
                            topBar.isCascadeExpanded = false;
                        } else {
                            topBar.isCascadeExpanded = false;
                            topBar.openCreateAccount();
                        }
                    }
                }
            }

            // FRONT CIRCLE: Active Profile Icon
            Rectangle {
                id: frontAvatarItem
                z: 2
                width: 36
                height: 36
                radius: 18
                anchors.verticalCenter: parent.verticalCenter
                x: 0
                color: theme.bgSurface
                border.color: frontHoverArea.containsMouse ? theme.borderActive : theme.borderCard
                border.width: 1.5

                scale: frontHoverArea.pressed ? 0.94 : (frontHoverArea.containsMouse ? 1.05 : 1.0)
                Behavior on scale {
                    NumberAnimation {
                        duration: 120
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: accountStore.activeAccountInitial
                    font.family: theme.fontFamily
                    font.weight: theme.weightBold
                    font.pixelSize: theme.fontSizeBody
                    color: theme.textPrimary
                }

                MouseArea {
                    id: frontHoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        topBar.openProfileModal();
                    }
                }
            }
        }
    }
}
