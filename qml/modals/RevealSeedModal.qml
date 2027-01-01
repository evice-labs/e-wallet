import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    required property var bridge

    property var mnemonicWords: []
    property string errorMessage: ""
    property bool isRevealing: false

    onErrorMessageChanged: {
        if (errorMessage.length > 0)
            errorMessageTimer.restart();
        else
            errorMessageTimer.stop();
    }

    Timer {
        id: errorMessageTimer
        interval: 4000
        repeat: false
        onTriggered: modal.errorMessage = ""
    }
    property bool isConfirmingBackup: false

    readonly property bool hasPhrase: mnemonicWords && mnemonicWords.length > 0

    title: modal.hasPhrase ? "Your Recovery Phrase" : "Reveal Recovery Phrase"
    dialogWidth: 540
    dialogHeight: Math.round(contentCol.implicitHeight + 110)

    Theme {
        id: theme
    }

    Connections {
        target: modal.bridge
        function onWalletStateChanged() {
            if (modal.bridge && modal.bridge.isLocked && modal.visible) {
                modal.close();
            }
        }
    }

    onVisibleChanged: {
        if (!visible) {
            modal.mnemonicWords = [];
            modal.errorMessage = "";
            modal.isRevealing = false;
            modal.isConfirmingBackup = false;
            passField.text = "";
        } else {
            passField.inputItem.forceActiveFocus();
        }
    }

    ColumnLayout {
        id: contentCol
        anchors.fill: parent
        spacing: 14

        // Step 1: Passphrase verification
        ColumnLayout {
            visible: !modal.hasPhrase
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: warnText.implicitHeight + 20
                radius: theme.radiusSmall
                color: Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.12)
                border.color: Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.35)
                border.width: 1

                Text {
                    id: warnText
                    anchors.fill: parent
                    anchors.margins: 10
                    text: "Anyone with your recovery phrase can access your funds and private keys. Make sure nobody can see your screen before continuing."
                    color: theme.accentOrange
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }
            }

            TextField {
                id: passField
                Layout.fillWidth: true
                useSurfaceFill: true
                label: "Master Password"
                placeholder: "Enter master password to decrypt phrase..."
                echoMode: TextInput.Password
                onAccepted: modal.submitReveal()
            }

            Text {
                visible: modal.errorMessage.length > 0
                Layout.fillWidth: true
                text: modal.errorMessage
                color: theme.statusDanger
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: theme.borderSubtle
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: modal.isRevealing ? "Decrypting..." : "Reveal Recovery Phrase"
                    isPrimary: true
                    isFlat: true
                    isCompact: true
                    enabled: !modal.isRevealing && passField.text.length > 0
                    onClicked: modal.submitReveal()
                }
            }
        }

        // Step 2: Recovery phrase display
        ColumnLayout {
            visible: modal.hasPhrase
            Layout.fillWidth: true
            spacing: 12

            Text {
                Layout.fillWidth: true
                text: "Write down these " + modal.mnemonicWords.length + " secret words in exact numerical order and store them in a safe offline location."
                color: theme.accentOrange
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                font.weight: Font.Medium
                wrapMode: Text.WordWrap
            }

            SeedPhraseGrid {
                Layout.fillWidth: true
                words: modal.mnemonicWords
            }

            Text {
                visible: modal.errorMessage.length > 0
                Layout.fillWidth: true
                text: modal.errorMessage
                color: theme.statusDanger
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: theme.borderSubtle
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: modal.isConfirmingBackup ? "Saving..." : "Done"
                    isPrimary: true
                    isFlat: true
                    isCompact: true
                    enabled: !modal.isConfirmingBackup
                    onClicked: {
                        if (modal.bridge.hasSeedVault && !modal.bridge.seedBackedUp) {
                            modal.confirmBackup();
                        } else {
                            modal.close();
                        }
                    }
                }
            }
        }
    }

    function submitReveal() {
        if (modal.isRevealing)
            return;
        var password = passField.text;
        if (!password) {
            modal.errorMessage = "Please enter your master password.";
            return;
        }

        modal.errorMessage = "";
        modal.isRevealing = true;

        modal.bridge.invoke("exportMnemonic", [password], function (res) {
            modal.isRevealing = false;
            passField.text = "";
            if (!modal.visible || (modal.bridge && modal.bridge.isLocked)) {
                modal.mnemonicWords = [];
                return;
            }
            if (res && res.ok && res.mnemonic) {
                modal.mnemonicWords = String(res.mnemonic).trim().split(/\s+/);
            } else {
                var raw = (res && res.error) ? String(res.error) : "";
                if (raw.indexOf("InvalidPassword") !== -1) {
                    modal.errorMessage = "Incorrect master passphrase. Please try again.";
                } else if (raw.indexOf("SeedVaultNotFound") !== -1) {
                    modal.errorMessage = "This keystore was created before encrypted recovery phrase storage was added. Back up wallet_storage.json instead.";
                } else if (raw.indexOf("WalletLocked") !== -1) {
                    modal.errorMessage = "Wallet is locked. Please unlock your vault first.";
                } else {
                    modal.errorMessage = raw || "Failed to decrypt recovery phrase";
                }
            }
        });
    }

    function confirmBackup() {
        if (modal.isConfirmingBackup)
            return;
        modal.errorMessage = "";
        modal.isConfirmingBackup = true;

        modal.bridge.invoke("setSeedBackedUp", [true], function (res) {
            modal.isConfirmingBackup = false;
            if (res && res.ok) {
                modal.close();
            } else {
                modal.errorMessage = (res && res.error) ? String(res.error) : "Failed to update backup status";
            }
        });
    }
}
