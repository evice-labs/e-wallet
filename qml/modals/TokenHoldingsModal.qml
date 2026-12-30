import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: "Token Holdings"
    subtitle: "All registered fungible token program holdings for this keystore"
    dialogWidth: 520
    dialogHeight: Math.min(540, Math.ceil(tokensListCol.implicitHeight + 16 + tokensFooter.implicitHeight + modal.chromeHeight))

    required property var accountStore

    signal openAddTokenModal

    Theme {
        id: theme
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        Flickable {
            id: tokensScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: tokensListCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: tokensListCol
                width: tokensScroll.width
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: tokensCardCol.implicitHeight + 24
                    radius: theme.radiusSmall
                    color: theme.bgSurface
                    border.color: "transparent"
                    border.width: 0

                    ColumnLayout {
                        id: tokensCardCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 0

                        Text {
                            visible: !modal.accountStore || !modal.accountStore.tokens || modal.accountStore.tokens.length === 0
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            Layout.bottomMargin: 8
                            horizontalAlignment: Text.AlignHCenter
                            text: "No token program holdings registered for active keystore."
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                        }

                        Repeater {
                            model: (modal.accountStore && modal.accountStore.tokens) ? modal.accountStore.tokens : []
                            delegate: ColumnLayout {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                spacing: 0

                                Rectangle {
                                    visible: index > 0
                                    Layout.fillWidth: true
                                    implicitHeight: 1
                                    color: theme.borderSubtle
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 10
                                    Layout.bottomMargin: 10
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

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
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: modelData.is_shielded ? "SHIELDED" : "PUBLIC"
                                                color: modelData.is_shielded ? theme.statusShielded : theme.statusPublic
                                                font.family: theme.fontFamily
                                                font.pixelSize: theme.fontSizeTiny
                                                font.weight: Font.Bold
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name + " • " + (modelData.holding_id || "Holding")
                                            color: theme.textMuted
                                            font.family: theme.fontMono
                                            font.pixelSize: theme.fontSizeTiny
                                            elide: Text.ElideMiddle
                                        }
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                        text: (modelData.formatted_balance || "0") + " " + modelData.symbol
                                        color: theme.textPrimary
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeSubtitle
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            id: tokensFooter
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: {
                    var count = (modal.accountStore && modal.accountStore.tokens) ? modal.accountStore.tokens.length : 0;
                    return count + " holding" + (count === 1 ? "" : "s") + " registered";
                }
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "+ Add Token Holding"
                isPrimary: true
                isFlat: true
                isCompact: true
                customHeight: 34
                onClicked: {
                    modal.close();
                    modal.openAddTokenModal();
                }
            }
        }
    }
}
