import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Rectangle {
    id: lockScreen

    required property var bridge
    required property var accountStore

    signal openRestoreModal

    color: theme.bgCanvas

    property string errorMessage: ""
    property bool isUnlocking: false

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
        onTriggered: lockScreen.errorMessage = ""
    }

    Theme {
        id: theme
    }

    Item {
        anchors.fill: parent

        // Two-column split card
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 760)
            height: Math.max(lockLeftCol.implicitHeight + theme.spacingXlarge * 2, 360)
            radius: 12
            color: theme.bgCanvas
            border.color: theme.borderSubtle
            border.width: 1
            clip: true

            RowLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true

                    ColumnLayout {
                        id: lockLeftCol
                        anchors.fill: parent
                        anchors.margins: theme.spacingXlarge
                        spacing: 14

                        // Header
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: theme.spacingTiny

                            Text {
                                Layout.fillWidth: true
                                text: "Keystore Locked"
                                color: theme.textPrimary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.titleText
                                font.weight: Font.Bold
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Argon2id + AES-256-GCM Memory Protection"
                                color: theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.secondaryText
                                wrapMode: Text.WordWrap
                            }
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        // Body
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 14

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "Master Vault Password"
                                    color: theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                }

                                TextField {
                                    id: passInput
                                    Layout.fillWidth: true
                                    useSurfaceFill: true
                                    placeholder: "Enter master passphrase to decrypt..."
                                    echoMode: TextInput.Password
                                    onAccepted: lockScreen.unlock()
                                }
                            }

                            Text {
                                visible: lockScreen.errorMessage.length > 0
                                Layout.fillWidth: true
                                text: lockScreen.errorMessage
                                color: theme.statusDanger
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                            }
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        // Footer
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Button {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                text: "Restore from Seed"
                                isPrimary: false
                                isFlat: true
                                onClicked: {
                                    lockScreen.openRestoreModal();
                                }
                            }

                            Button {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                text: lockScreen.isUnlocking ? "Decrypting Vault..." : "Unlock Keystore"
                                isPrimary: true
                                isFlat: true
                                enabled: !lockScreen.isUnlocking && passInput.text.length > 0
                                onClicked: lockScreen.unlock()
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: Qt.resolvedUrl("../assets/sailBerth.jpg")
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
            }
        }
    }

    function unlock() {
        if (passInput.text.length === 0)
            return;
        lockScreen.errorMessage = "";
        lockScreen.isUnlocking = true;

        bridge.invoke("unlockWallet", [passInput.text], function (res) {
            if (res && res.ok) {
                passInput.text = "";
                accountStore.refreshAccounts(function () {
                    lockScreen.isUnlocking = false;
                });
                accountStore.refreshTokens();
            } else {
                lockScreen.isUnlocking = false;
                var err = (res && res.error) ? String(res.error) : "";
                if (!err || err.indexOf("InvalidPassword") !== -1) {
                    lockScreen.errorMessage = "Incorrect master password or decryption failed";
                } else {
                    lockScreen.errorMessage = err;
                }
            }
        });
    }
}
