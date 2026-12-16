import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Card {
    id: balanceCard

    required property var bridge
    required property var accountStore

    implicitHeight: Math.max(295, balanceBody.implicitHeight + 88)

    signal openAddTokenModal
    property string activeAssetTab: "native" // "native" | "tokens"

    z: 1
    title: "Your Balance"

    ColumnLayout {
        id: balanceBody
        anchors.fill: parent
        spacing: 12

        // BODY: Total Balance, Asset Switcher & Allocations

        // Asset View Selector & Total Balance (Responsive Layout)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                ColumnLayout {
                    spacing: 2
                    Layout.fillWidth: true

                    Text {
                        text: balanceCard.activeAssetTab === "native" ? "Total LGO Balance (units)" : "Fungible Token Holdings"
                        color: theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }

                    Text {
                        text: {
                            if (balanceCard.activeAssetTab === "native") {
                                return accountStore.activeTotalBalance;
                            } else {
                                var count = (accountStore.tokens && accountStore.tokens.length) || 0;
                                return count + " Registered Token" + (count === 1 ? "" : "s");
                            }
                        }
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: {
                            if (balanceCard.activeAssetTab === "native") {
                                return balanceCard.width < 460 ? theme.fontSizeHero : theme.fontSizeDisplay;
                            }
                            return balanceCard.width < 460 ? theme.fontSizeTitle : theme.fontSizeHero;
                        }
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Item {
                    Layout.fillWidth: true
                    visible: balanceCard.width >= 500
                }

                // Desktop / Wide mode: Tabs beside balance
                SegmentedBar {
                    visible: balanceCard.width >= 500
                    Layout.alignment: Qt.AlignVCenter

                    TabButton {
                        text: "LEZ Native"
                        isActive: balanceCard.activeAssetTab === "native"
                        onClicked: balanceCard.activeAssetTab = "native"
                    }

                    TabButton {
                        text: "Token Program"
                        isActive: balanceCard.activeAssetTab === "tokens"
                        onClicked: {
                            balanceCard.activeAssetTab = "tokens";
                            accountStore.refreshTokens();
                        }
                    }
                }
            }

            // Compact / Narrow mode: Tabs below balance to prevent horizontal overflow
            SegmentedBar {
                visible: balanceCard.width < 500

                TabButton {
                    text: "LEZ Native"
                    isActive: balanceCard.activeAssetTab === "native"
                    onClicked: balanceCard.activeAssetTab = "native"
                }

                TabButton {
                    text: "Token Program"
                    isActive: balanceCard.activeAssetTab === "tokens"
                    onClicked: {
                        balanceCard.activeAssetTab = "tokens";
                        accountStore.refreshTokens();
                    }
                }
            }
        }

        // VIEW 2: Token Program Holdings List
        ColumnLayout {
            visible: balanceCard.activeAssetTab === "tokens"
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: accountStore.tokens || []
                delegate: Rectangle {
                    Layout.fillWidth: true
                    height: 46
                    radius: theme.radiusSmall
                    color: theme.bgSurfaceElevated
                    border.color: "transparent"
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        // Token Symbol Badge & Name
                        ColumnLayout {
                            spacing: 1
                            Row {
                                spacing: 8
                                Text {
                                    text: modelData.symbol
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeBody
                                    font.weight: Font.Bold
                                }
                                Text {
                                    text: modelData.is_shielded ? "SHIELDED" : "PUBLIC"
                                    color: modelData.is_shielded ? theme.statusShielded : theme.statusPublic
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.Bold
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                            Text {
                                text: modelData.name + " • " + (modelData.holding_id || "Holding")
                                color: theme.textMuted
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // Token Balance
                        Text {
                            text: (modelData.formatted_balance || "0") + " " + modelData.symbol
                            color: theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTitle
                            font.weight: Font.Bold
                        }
                    }
                }
            }

            Text {
                id: addTokenNoticeText
                visible: !accountStore.tokens || accountStore.tokens.length === 0
                text: "No token program holdings found for active keystore"
                color: theme.textMuted
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
            }

            Text {
                id: addTokenActionText
                text: "+ Add Token Holding"
                color: addTokenMouseArea.containsMouse ? theme.borderActive : theme.textPrimary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                font.weight: Font.Bold

                Behavior on color {
                    ColorAnimation {
                        duration: 50
                    }
                }

                MouseArea {
                    id: addTokenMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: balanceCard.openAddTokenModal()
                }
            }
        }

        // FLEXIBLE EXPANDING SPACER
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
