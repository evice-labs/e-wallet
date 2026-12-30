import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    required property var accountStore

    title: "Receive"
    subtitle: "Share your address or receive keys for incoming transfers"
    dialogWidth: 440
    dialogHeight: Math.min(480, Math.ceil(receiveCol.implicitHeight) + 132)

    property string addrCopyStatus: ""
    property string keyCopyStatus: ""

    readonly property var activeAcc: modal.accountStore ? modal.accountStore.activeAccount : null
    readonly property bool isPrivAcc: !!(activeAcc && (activeAcc.is_private === true || activeAcc.privacy === "private"))
    readonly property string accountAddress: activeAcc && activeAcc.account_id ? String(activeAcc.account_id) : ""
    readonly property string shareableKey: activeAcc ? (isPrivAcc ? String(activeAcc.private_receive_keys || "") : String(activeAcc.public_key || "")) : ""

    Theme {
        id: theme
    }

    TextEdit {
        id: copyHelper
        visible: false
    }

    Timer {
        id: addrCopyTimer
        interval: 2000
        repeat: false
        onTriggered: modal.addrCopyStatus = ""
    }

    Timer {
        id: keyCopyTimer
        interval: 2000
        repeat: false
        onTriggered: modal.keyCopyStatus = ""
    }

    function copyText(value, isShareableKey) {
        if (!value || value.length === 0)
            return;
        copyHelper.text = value;
        copyHelper.selectAll();
        copyHelper.copy();
        if (isShareableKey) {
            modal.keyCopyStatus = "Copied!";
            keyCopyTimer.restart();
        } else {
            modal.addrCopyStatus = "Copied!";
            addrCopyTimer.restart();
        }
    }

    ColumnLayout {
        id: receiveCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 14

        // Active Account Summary
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: theme.bgSurfaceSubtle
                border.color: modal.isPrivAcc ? theme.statusShielded : theme.statusPublic
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: modal.accountStore ? modal.accountStore.activeAccountInitial : "•"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeBody
                    font.weight: Font.Bold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: modal.accountStore ? modal.accountStore.activeAccountName : "No Account"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeBody
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    text: modal.isPrivAcc ? "SHIELDED ACCOUNT" : "PUBLIC ACCOUNT"
                    color: modal.isPrivAcc ? theme.statusShielded : theme.statusPublic
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        // 1. Account Address
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "ACCOUNT ADDRESS"
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                font.weight: Font.Bold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: 38
                    radius: theme.radiusSmall
                    color: theme.bgSurfaceSubtle
                    clip: true

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        text: modal.accountAddress.length > 0 ? modal.accountAddress : "No address available"
                        color: theme.textPrimary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                        elide: Text.ElideMiddle
                    }
                }

                Button {
                    text: modal.addrCopyStatus.length > 0 ? modal.addrCopyStatus : "Copy"
                    isCompact: true
                    isPrimary: modal.addrCopyStatus.length > 0
                    isFlat: true
                    customWidth: 86
                    customHeight: 38
                    enabled: modal.accountAddress.length > 0
                    onClicked: modal.copyText(modal.accountAddress, false)
                }
            }
        }

        // 2. Shareable Key for External Senders (Initial Public Key / Private npk:vpk)
        ColumnLayout {
            visible: modal.shareableKey.length > 0
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: modal.isPrivAcc ? "PRIVATE RECEIVE KEYS (npk:vpk)" : "INITIAL PUBLIC KEY (FIRST EXTERNAL TRANSFER)"
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: 38
                    radius: theme.radiusSmall
                    color: theme.bgSurfaceSubtle
                    clip: true

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        text: modal.shareableKey
                        color: theme.textPrimary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                        elide: Text.ElideMiddle
                    }
                }

                Button {
                    text: modal.keyCopyStatus.length > 0 ? modal.keyCopyStatus : "Copy Key"
                    isCompact: true
                    isPrimary: modal.keyCopyStatus.length > 0
                    isFlat: true
                    customWidth: 86
                    customHeight: 38
                    onClicked: modal.copyText(modal.shareableKey, true)
                }
            }
        }

        Text {
            visible: modal.isPrivAcc
            Layout.fillWidth: true
            text: "Share npk:vpk when receiving shielded assets from another wallet."
            color: theme.textMuted
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeTiny
            wrapMode: Text.WordWrap
        }

        Text {
            visible: !modal.isPrivAcc && modal.shareableKey.length > 0
            Layout.fillWidth: true
            text: "New unadmitted public accounts require the Initial Public Key for their first incoming transfer."
            color: theme.textMuted
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeTiny
            wrapMode: Text.WordWrap
        }
    }
}
