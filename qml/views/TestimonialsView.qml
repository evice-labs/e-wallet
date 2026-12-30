import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Item {
    id: testimonialCard

    required property var bridge
    required property var accountStore
    property var testimonialCtrl: null
    property var ledgerViewRef: null

    implicitWidth: 420
    implicitHeight: testimonialCol.implicitHeight

    Theme {
        id: theme
    }

    Connections {
        target: testimonialCtrl
        function onBroadcastSuccess(txHash, message) {
            if (testimonialCard.ledgerViewRef) {
                var previewText = "\"" + message + "\"";
                var senderId = (accountStore && accountStore.activeAccount) ? accountStore.activeAccount.account_id : "";
                var gasInfo = (testimonialCtrl && testimonialCtrl.calculateGas) ? testimonialCtrl.calculateGas(message) : null;
                var gasUsedStr = gasInfo ? gasInfo.displayStr : "3,778";
                var gasLimitStr = gasInfo ? gasInfo.gasLimitFormatted : "10,000,000";
                testimonialCard.ledgerViewRef.addActivity(testimonialCtrl ? testimonialCtrl.activeAuthor : "Active Account", "Ledger", "Testimonials", previewText, "On-Chain Broadcast", false, txHash, gasUsedStr, "Pending", "Public ➝ zkVM Contract", senderId, gasLimitStr);
            }
        }
    }

    ColumnLayout {
        id: testimonialCol
        anchors.fill: parent
        spacing: 12

        // Section Title
        Text {
            text: "Testimonials"
            color: theme.textPrimary
            font.family: theme.fontFamily
            font.pixelSize: 20
            font.weight: Font.Bold
        }

        // Outlined Card Surface
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: testimonialInnerCol.implicitHeight + 32
            radius: 12
            color: "transparent"
            border.color: theme.borderSubtle
            border.width: 1

            ColumnLayout {
                id: testimonialInnerCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                // Target Contract Info & Automatic Active Account Author Readout
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Target: Public/4VCQdNTLDSuex6EyVW7zGDo6EKN6C2FdA9wbYVWLWXak"
                        color: theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        spacing: 4
                        Text {
                            text: "Posting as:"
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                        }
                        Text {
                            text: (testimonialCtrl && testimonialCtrl.activeAuthor.length > 0) ? testimonialCtrl.activeAuthor : accountStore.activeAccountName
                            color: theme.statusPublic
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: Font.DemiBold
                        }
                    }
                }

                // Message Input Field
                TextField {
                    id: msgInput
                    Layout.fillWidth: true
                    useSurfaceFill: true
                    placeholder: "Say something on-chain..."
                    text: testimonialCtrl ? testimonialCtrl.messageInput : ""
                    onTextChanged: {
                        if (testimonialCtrl && testimonialCtrl.messageInput !== text) {
                            testimonialCtrl.messageInput = text;
                        }
                    }
                }

                // Input Metadata Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        visible: !!(testimonialCtrl && testimonialCtrl.statusMessage.length > 0)
                        Layout.fillWidth: true
                        text: testimonialCtrl ? testimonialCtrl.statusMessage : ""
                        color: (testimonialCtrl && testimonialCtrl.isSuccessStatus) ? theme.statusSuccess : theme.accentOrange
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        elide: Text.ElideRight
                    }

                    Item {
                        visible: !(testimonialCtrl && testimonialCtrl.statusMessage.length > 0)
                        Layout.fillWidth: true
                    }

                    Text {
                        text: (testimonialCtrl ? testimonialCtrl.currentByteLength : 0) + " / 280 B"
                        color: (testimonialCtrl && testimonialCtrl.remainingBytes < 0) ? theme.statusDanger : theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                        Layout.alignment: Qt.AlignRight
                    }
                }

                // Flexible Expanding Spacer
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                // Footer Action Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item {
                        Layout.fillWidth: true
                    }

                    Button {
                        id: broadcastBtn
                        text: (testimonialCtrl && testimonialCtrl.isBroadcasting) ? "Broadcasting..." : "Broadcast"
                        isCompact: true
                        isPrimary: true
                        customHeight: 34
                        enabled: testimonialCtrl !== null && testimonialCtrl.isValid
                        onClicked: {
                            if (testimonialCtrl) {
                                testimonialCtrl.broadcast();
                            }
                        }
                    }
                }
            }
        }
    }
}
