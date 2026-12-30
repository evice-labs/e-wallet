import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: header

    required property var bridge
    required property var accountStore
    required property var nftStore
    property string activeView: "wallet" // "wallet" | "nfts"
    property bool menuOpen: false

    signal selectView(string viewName)
    signal openProfileModal

    implicitWidth: 640
    implicitHeight: 46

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

    Theme {
        id: theme
    }

    // Outside-click backdrop for closing the dropdown menu cleanly
    MouseArea {
        visible: header.menuOpen
        x: -2000
        y: -2000
        width: 5000
        height: 5000
        z: 40
        onClicked: header.menuOpen = false
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12
        z: 50

        // Left: View Switcher Dropdown ("Wallet ▾" / "NFTs ▾")
        Item {
            id: viewTrigger
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: triggerRow.implicitWidth + 10
            implicitHeight: 42
            z: 50

            RowLayout {
                id: triggerRow
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    text: header.activeView === "nfts" ? "NFTs" : "Wallet"
                    color: triggerMouse.containsMouse ? theme.textSecondary : theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: 28
                    font.weight: Font.Bold

                    Behavior on color {
                        ColorAnimation {
                            duration: 100
                        }
                    }
                }

                Rectangle {
                    visible: header.activeView === "wallet" && header.pendingNftCount > 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: pendingDotLbl.implicitWidth + 10
                    implicitHeight: 18
                    radius: 9
                    color: Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.22)

                    Text {
                        id: pendingDotLbl
                        anchors.centerIn: parent
                        text: header.pendingNftCount + "!"
                        color: theme.accentOrange
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        font.weight: Font.Bold
                    }
                }

                Image {
                    source: "../assets/icons/Dropdown.png"
                    Layout.alignment: Qt.AlignVCenter
                    Layout.topMargin: 2
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    smooth: true
                    opacity: triggerMouse.containsMouse ? 0.5 : 0.9
                    rotation: header.menuOpen ? 180 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 100
                        }
                    }

                    Behavior on rotation {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutQuad
                        }
                    }
                }
            }

            MouseArea {
                id: triggerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: header.menuOpen = !header.menuOpen
            }

            // Floating Dropdown Menu
            Rectangle {
                id: dropdownMenu
                visible: header.menuOpen
                anchors.top: parent.bottom
                anchors.topMargin: 6
                anchors.left: parent.left
                width: 196
                height: menuCol.implicitHeight + 12
                radius: theme.radiusLarge
                color: theme.bgSurface
                border.color: "transparent"
                border.width: 0
                z: 60

                ColumnLayout {
                    id: menuCol
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2

                    // Wallet Menu Item
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: theme.radiusMedium
                        color: walletItemMouse.containsMouse ? theme.bgSurfaceElevated : (header.activeView === "wallet" ? Qt.rgba(1.0, 1.0, 1.0, 0.06) : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: "Wallet"
                                color: header.activeView === "wallet" ? theme.textPrimary : theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeBody
                                font.weight: header.activeView === "wallet" ? Font.Bold : Font.Medium
                            }
                        }

                        MouseArea {
                            id: walletItemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                header.menuOpen = false;
                                header.selectView("wallet");
                            }
                        }
                    }

                    // NFTs Menu Item
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: theme.radiusMedium
                        color: nftItemMouse.containsMouse ? theme.bgSurfaceElevated : (header.activeView === "nfts" ? Qt.rgba(1.0, 1.0, 1.0, 0.06) : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: "NFTs"
                                color: header.activeView === "nfts" ? theme.textPrimary : theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeBody
                                font.weight: header.activeView === "nfts" ? Font.Bold : Font.Medium
                            }

                            Rectangle {
                                visible: header.pendingNftCount > 0 || header.ownedNftCount > 0
                                implicitWidth: nftCountLbl.implicitWidth + 10
                                implicitHeight: 18
                                radius: 9
                                color: header.pendingNftCount > 0 ? Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.22) : theme.bgInsetTrough

                                Text {
                                    id: nftCountLbl
                                    anchors.centerIn: parent
                                    text: header.pendingNftCount > 0 ? (header.pendingNftCount + "!") : String(header.ownedNftCount)
                                    color: header.pendingNftCount > 0 ? theme.accentOrange : theme.textSecondary
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.Bold
                                }
                            }
                        }

                        MouseArea {
                            id: nftItemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                header.menuOpen = false;
                                header.selectView("nfts");
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        // Right: Clickable Profile Trigger (Account Name + Status Dot)
        Rectangle {
            id: profileTrigger
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: profileRow.implicitWidth + 8
            implicitHeight: 42
            color: "transparent"

            RowLayout {
                id: profileRow
                anchors.centerIn: parent
                spacing: 0

                ColumnLayout {
                    spacing: 1

                    Text {
                        Layout.alignment: Qt.AlignRight
                        Layout.maximumWidth: 180
                        text: header.accountDisplayName
                        color: profileMouse.containsMouse ? theme.textSecondary : theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeBody
                        font.weight: Font.Bold
                        elide: Text.ElideRight

                        Behavior on color {
                            ColorAnimation {
                                duration: 100
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 5

                        Rectangle {
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: header.accountStatusColor
                        }

                        Text {
                            text: header.accountStatusWord
                            color: header.accountStatusColor
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            MouseArea {
                id: profileMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    header.menuOpen = false;
                    header.openProfileModal();
                }
            }
        }
    }
}
