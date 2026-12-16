import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Card {
    id: testimonialCard

    required property var bridge
    required property var accountStore
    property var testimonialCtrl: null
    property var ledgerViewRef: null

    implicitHeight: Math.max(204, testimonialBody.implicitHeight + 88)
    title: "Testimonial & Broadcast"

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
        id: testimonialBody
        anchors.fill: parent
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

            // System-derived Author Affordance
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

        // Single Intuitive Message Input Field
        TextField {
            id: msgInput
            Layout.fillWidth: true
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

            // Status Feedback Readout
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

            // Compact Byte Counter
            Text {
                text: (testimonialCtrl ? testimonialCtrl.currentByteLength : 0) + "/280 B"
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
