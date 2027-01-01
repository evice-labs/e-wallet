import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: "Restore Vault from Secret Phrase"
    dialogWidth: 520
    dialogHeight: Math.max(390, contentCol.implicitHeight + 124)

    required property var bridge
    required property var accountStore

    property string errorMessage: ""
    property bool isRestoring: false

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
    readonly property int enteredWordCount: {
        var trimmed = mnemonicInput.text.trim();
        if (!trimmed)
            return 0;
        return trimmed.split(/\s+/).length;
    }

    Theme {
        id: theme
    }

    ColumnLayout {
        id: contentCol
        anchors.fill: parent
        spacing: 14

        Text {
            Layout.fillWidth: true
            text: modal.enteredWordCount > 0 ? ("Detected " + modal.enteredWordCount + " words (supports 12, 15, 18, 21, or 24-word BIP-39 phrases), followed by a new master encryption password.") : "Enter your 12, 15, 18, 21, or 24-word BIP-39 mnemonic phrase separated by spaces, followed by a new master encryption password."
            color: theme.textSecondary
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeBody
            wrapMode: Text.WordWrap
        }

        TextField {
            id: mnemonicInput
            Layout.fillWidth: true
            useSurfaceFill: true
            placeholder: "Enter 12, 15, 18, 21, or 24 words separated by spaces..."
        }

        TextField {
            id: newPassInput
            Layout.fillWidth: true
            useSurfaceFill: true
            placeholder: "New master password (min 8 chars)"
            echoMode: TextInput.Password
        }

        TextField {
            id: confirmPassInput
            Layout.fillWidth: true
            useSurfaceFill: true
            placeholder: "Confirm new master password"
            echoMode: TextInput.Password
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

        Item {
            Layout.fillHeight: true
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        RowLayout {
            Layout.fillWidth: true

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: modal.isRestoring ? "Restoring..." : "Restore & Unlock"
                isPrimary: true
                isFlat: true
                enabled: !modal.isRestoring
                onClicked: modal.submitRestore()
            }
        }
    }

    function formatRestoreError(rawErr) {
        var msg = String(rawErr || "");
        if (msg.indexOf("InvalidChecksum") !== -1 || msg.indexOf("Invalid mnemonic") !== -1 || msg.indexOf("UnknownWord") !== -1 || msg.indexOf("BadWordCount") !== -1) {
            return "Invalid seed phrase for this keystore: words or word order do not match a valid BIP-39 checksum (" + msg + "). Please verify your seed or create a new wallet.";
        }
        return msg || "Failed to restore wallet";
    }

    function submitRestore() {
        if (modal.isRestoring)
            return;
        modal.errorMessage = "";
        var m = mnemonicInput.text.trim();
        var words = m.length > 0 ? m.split(/\s+/) : [];
        var validCounts = [12, 15, 18, 21, 24];
        if (validCounts.indexOf(words.length) === -1) {
            modal.errorMessage = "Mnemonic phrase must be 12, 15, 18, 21, or 24 words (got " + words.length + ")";
            return;
        }

        var p1 = newPassInput.text;
        var p2 = confirmPassInput.text;
        if (p1.length < 8) {
            modal.errorMessage = "Password must be at least 8 characters long";
            return;
        }
        if (p1 !== p2) {
            modal.errorMessage = "Passwords do not match";
            return;
        }

        modal.isRestoring = true;
        bridge.invoke("restoreWallet", [m, p1], function (res) {
            modal.isRestoring = false;
            if (res && res.ok) {
                mnemonicInput.text = "";
                newPassInput.text = "";
                confirmPassInput.text = "";
                accountStore.refreshAccounts();
                modal.close();
            } else {
                modal.errorMessage = modal.formatRestoreError(res && res.error ? res.error : "");
            }
        });
    }
}
