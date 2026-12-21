import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    required property var bridge
    required property var accountStore
    property var nftStore: null

    signal openRestoreWalletModal
    signal openIdentityModal
    signal openRevealSeedModal

    property bool isEditingName: false
    property string newNameInput: ""
    property string copyStatus: ""
    property string receiveKeyCopyStatus: ""

    // Change Vault Password state
    property bool isChangingPassword: false
    property string passwordChangeError: ""
    property string passwordChangeSuccess: ""
    property bool isSubmittingPassword: false

    // Storage location copy state
    property string storageCopyStatus: ""

    // Connected dApps state
    property var connectedSessions: []
    property bool isLoadingSessions: false

    // Delete Account state
    property bool isConfirmingDelete: false
    property string deleteError: ""

    // NFT Media Privacy state
    property string mediaPolicyStatus: ""
    property string mediaPolicyError: ""

    onVisibleChanged: {
        if (visible) {
            refreshSessions(true);
            if (modal.nftStore) {
                modal.mediaPolicyStatus = "";
                modal.mediaPolicyError = "";
                modal.nftStore.refreshMediaPolicy(function () {
                    storageApiUrlInput.text = modal.nftStore.logosStorageApiUrl || "";
                });
            }
        } else {
            isConfirmingDelete = false;
            deleteError = "";
        }
    }

    dialogWidth: 540
    dialogHeight: 560
    title: "Wallet Settings"

    Theme {
        id: theme
    }

    Timer {
        id: copyTimer
        interval: 2000
        repeat: false
        onTriggered: modal.copyStatus = ""
    }

    Timer {
        id: receiveKeyCopyTimer
        interval: 2000
        repeat: false
        onTriggered: modal.receiveKeyCopyStatus = ""
    }

    Timer {
        id: storageCopyTimer
        interval: 2000
        repeat: false
        onTriggered: modal.storageCopyStatus = ""
    }

    Timer {
        id: resetPasswordChangeTimer
        interval: 2500
        repeat: false
        onTriggered: {
            modal.isChangingPassword = false;
            modal.passwordChangeSuccess = "";
            modal.passwordChangeError = "";
        }
    }

    TextEdit {
        id: copyHelper
        visible: false
    }

    Connections {
        target: modal.bridge
        function onWalletStateChanged() {
            if (modal.visible) {
                modal.refreshSessions(false);
            }
        }
    }

    Connections {
        target: Qt.application
        function onStateChanged() {
            if (Qt.application.state === Qt.ApplicationActive && modal.visible) {
                modal.refreshSessions(false);
            }
        }
    }

    Component.onCompleted: {
        refreshSessions(true);
    }

    function refreshSessions(showLoading) {
        if (!modal.bridge)
            return;
        if (showLoading)
            modal.isLoadingSessions = true;
        modal.bridge.invoke("listSessions", [], function (res) {
            modal.isLoadingSessions = false;
            if (res && res.ok && Array.isArray(res.sessions)) {
                var externalSessions = [];
                for (var i = 0; i < res.sessions.length; i++) {
                    var s = res.sessions[i];
                    // Filter out internal wallet sessions so only genuine third-party dApps are displayed
                    if (s && s.caller_identity && s.caller_identity !== "internal_wallet_ui" && !s.caller_identity.startsWith("internal_")) {
                        externalSessions.push(s);
                    }
                }
                modal.connectedSessions = externalSessions;
            } else {
                modal.connectedSessions = [];
            }
        });
    }

    function revokeDApp(sessionId) {
        if (!sessionId || !modal.bridge)
            return;
        modal.bridge.invoke("revokeSession", [sessionId], function (res) {
            refreshSessions(false);
        });
    }

    function revokeCapability(sessionId, accountId, grantKind) {
        if (!sessionId || !grantKind || !modal.bridge)
            return;
        modal.bridge.invoke("revokeSessionGrant", [sessionId, accountId || "", grantKind], function (res) {
            refreshSessions(false);
        });
    }

    function saveRename() {
        if (!accountStore.activeAccount)
            return;
        var newLabel = renameField.text.trim();
        if (newLabel.length === 0)
            return;
        var isPriv = !!(accountStore.activeAccount && accountStore.activeAccount.is_private);
        accountStore.setAccountLabel(accountStore.activeAccount.account_id, newLabel, isPriv, function (res) {
            modal.isEditingName = false;
        });
    }

    function submitPasswordChange() {
        var curPass = currentPassField.text;
        var newPass = newPassField.text;
        var confPass = confirmPassField.text;

        if (curPass.length === 0) {
            modal.passwordChangeError = "Please enter your current password.";
            return;
        }
        if (newPass.length < 8) {
            modal.passwordChangeError = "New password must be at least 8 characters.";
            return;
        }
        if (newPass === curPass) {
            modal.passwordChangeError = "New password must be different from current password.";
            return;
        }
        if (newPass !== confPass) {
            modal.passwordChangeError = "New passwords do not match.";
            return;
        }

        modal.isSubmittingPassword = true;
        modal.passwordChangeError = "";
        modal.passwordChangeSuccess = "";

        // Directly invoke changePassword implemented in SDK & Core Module
        modal.bridge.invoke("changePassword", [curPass, newPass], function (res) {
            modal.isSubmittingPassword = false;
            if (res && res.ok) {
                modal.passwordChangeSuccess = "Vault password updated successfully!";
                modal.passwordChangeError = "";
                currentPassField.text = "";
                newPassField.text = "";
                confirmPassField.text = "";
                resetPasswordChangeTimer.restart();
            } else {
                var errStr = (res && res.error) ? String(res.error) : "Failed to update vault password.";
                if (errStr.toLowerCase().indexOf("method not found") !== -1) {
                    modal.passwordChangeError = "Backend module 'e_wallet_core' binary does not yet export changePassword (requires core module rebuild).";
                } else if (errStr.indexOf("InvalidPassword") !== -1) {
                    modal.passwordChangeError = "Current password is incorrect.";
                } else {
                    modal.passwordChangeError = errStr;
                }
            }
        });
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // SCROLLABLE BODY CONTAINER
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Flickable {
                id: flickable
                anchors.fill: parent
                anchors.rightMargin: scrollTrack.visible ? 10 : 0
                contentWidth: width
                contentHeight: settingsCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                Behavior on contentY {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutQuad
                    }
                }

                TapHandler {
                    onTapped: flickable.forceActiveFocus()
                }

                WheelHandler {
                    id: wheelHandler
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        var step = (event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y) * 1.0;
                        var maxScroll = Math.max(0, flickable.contentHeight - flickable.height);
                        flickable.contentY = Math.max(0, Math.min(maxScroll, flickable.contentY - step));
                    }
                }

                ColumnLayout {
                    id: settingsCol
                    width: flickable.width
                    spacing: 14

                    // CARD 1: ACCOUNT & VAULT SECURITY
                    Card {
                        Layout.fillWidth: true
                        title: "Account Configuration"

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            // 1. ADDRESS
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    height: 36
                                    clip: true
                                    radius: theme.radiusSmall
                                    color: theme.bgSurfaceSubtle
                                    border.color: "transparent"
                                    border.width: 0

                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        verticalAlignment: Text.AlignVCenter
                                        text: modal.accountStore.activeAccount ? modal.accountStore.activeAccount.account_id : "No address available"
                                        color: theme.textPrimary
                                        font.family: theme.fontMono
                                        font.pixelSize: theme.fontSizeSmall
                                        elide: Text.ElideMiddle
                                    }
                                }

                                Button {
                                    text: modal.copyStatus.length > 0 ? modal.copyStatus : "Copy Address"
                                    isCompact: true
                                    isPrimary: modal.copyStatus.length > 0
                                    isFlat: true
                                    customWidth: 90
                                    customHeight: 36
                                    Layout.preferredWidth: 90
                                    Layout.minimumWidth: 90
                                    Layout.maximumWidth: 90
                                    onClicked: {
                                        if (modal.accountStore.activeAccount && modal.accountStore.activeAccount.account_id) {
                                            copyHelper.text = modal.accountStore.activeAccount.account_id;
                                            copyHelper.selectAll();
                                            copyHelper.copy();
                                            modal.copyStatus = "Copied!";
                                            copyTimer.restart();
                                        }
                                    }
                                }
                            }

                            // 1b. SHAREABLE KEY FOR EXTERNAL SENDERS (Initial Public Key / Private npk:vpk)
                            ColumnLayout {
                                id: shareableKeySection
                                Layout.fillWidth: true
                                spacing: 4
                                readonly property var activeAcc: modal.accountStore ? modal.accountStore.activeAccount : null
                                readonly property bool isPrivAcc: !!(activeAcc && (activeAcc.is_private === true || activeAcc.privacy === "private"))
                                readonly property string shareableKey: activeAcc ? (isPrivAcc ? (activeAcc.private_receive_keys || "") : (activeAcc.public_key || "")) : ""
                                visible: shareableKey.length > 0

                                Text {
                                    Layout.fillWidth: true
                                    text: shareableKeySection.isPrivAcc ? "Private Receive Keys (npk:vpk — required when receiving from other wallets)" : "Initial Public Key (required for first transfer to a new wallet)"
                                    color: theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    elide: Text.ElideRight
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        height: 36
                                        clip: true
                                        radius: theme.radiusSmall
                                        color: theme.bgSurfaceSubtle
                                        border.color: "transparent"
                                        border.width: 0

                                        Text {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            verticalAlignment: Text.AlignVCenter
                                            text: shareableKeySection.shareableKey
                                            color: theme.textPrimary
                                            font.family: theme.fontMono
                                            font.pixelSize: theme.fontSizeSmall
                                            elide: Text.ElideMiddle
                                        }
                                    }

                                    Button {
                                        text: modal.receiveKeyCopyStatus.length > 0 ? modal.receiveKeyCopyStatus : (shareableKeySection.isPrivAcc ? "Copy Priv Keys" : "Copy Pub Key")
                                        isCompact: true
                                        isPrimary: modal.receiveKeyCopyStatus.length > 0
                                        isFlat: true
                                        customWidth: 90
                                        customHeight: 36
                                        Layout.preferredWidth: 90
                                        Layout.minimumWidth: 90
                                        Layout.maximumWidth: 90
                                        onClicked: {
                                            if (shareableKeySection.shareableKey.length > 0) {
                                                copyHelper.text = shareableKeySection.shareableKey;
                                                copyHelper.selectAll();
                                                copyHelper.copy();
                                                modal.receiveKeyCopyStatus = "Copied!";
                                                receiveKeyCopyTimer.restart();
                                            }
                                        }
                                    }
                                }
                            }

                            // 2. ACCOUNT NAME
                            RowLayout {
                                Layout.fillWidth: true
                                visible: !modal.isEditingName
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: modal.accountStore.activeAccountName
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Button {
                                    text: "Rename"
                                    isCompact: true
                                    customHeight: 26
                                    customWidth: 78
                                    onClicked: {
                                        var curName = modal.accountStore.activeAccountName;
                                        modal.newNameInput = curName;
                                        renameField.text = curName;
                                        modal.isEditingName = true;
                                    }
                                }
                            }

                            // Edit Mode for Name
                            RowLayout {
                                Layout.fillWidth: true
                                visible: modal.isEditingName
                                spacing: 6

                                TextField {
                                    id: renameField
                                    Layout.fillWidth: true
                                    placeholder: "Enter new label..."
                                    text: modal.newNameInput
                                    onAccepted: saveRename()
                                }

                                Button {
                                    text: "Save"
                                    isCompact: true
                                    isPrimary: true
                                    isFlat: true
                                    customHeight: 28
                                    onClicked: saveRename()
                                }

                                Button {
                                    text: "Cancel"
                                    isCompact: true
                                    customHeight: 28
                                    onClicked: {
                                        modal.isEditingName = false;
                                    }
                                }
                            }

                            // Subtle Divider
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            // 3. CHANGE VAULT PASSWORD
                            RowLayout {
                                Layout.fillWidth: true
                                visible: !modal.isChangingPassword
                                spacing: 8

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: "Vault Password"
                                        color: theme.textPrimary
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Master encryption passphrase protecting your keystore"
                                        color: theme.textMuted
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeTiny
                                        elide: Text.ElideRight
                                    }
                                }

                                Button {
                                    text: "Change"
                                    isCompact: true
                                    customHeight: 26
                                    customWidth: 78
                                    onClicked: {
                                        modal.passwordChangeError = "";
                                        modal.passwordChangeSuccess = "";
                                        modal.isChangingPassword = true;
                                    }
                                }
                            }

                            // Expanded Change Password Form
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: modal.isChangingPassword
                                spacing: 8

                                Text {
                                    text: "Change Vault Password"
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                }

                                TextField {
                                    id: currentPassField
                                    Layout.fillWidth: true
                                    placeholder: "Current Password"
                                    echoMode: TextInput.Password
                                }

                                TextField {
                                    id: newPassField
                                    Layout.fillWidth: true
                                    placeholder: "New Password (min 8 chars)"
                                    echoMode: TextInput.Password
                                }

                                TextField {
                                    id: confirmPassField
                                    Layout.fillWidth: true
                                    placeholder: "Confirm New Password"
                                    echoMode: TextInput.Password
                                    onAccepted: submitPasswordChange()
                                }

                                Text {
                                    visible: modal.passwordChangeError.length > 0
                                    text: modal.passwordChangeError
                                    color: theme.statusDanger
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }

                                Text {
                                    visible: modal.passwordChangeSuccess.length > 0
                                    text: modal.passwordChangeSuccess
                                    color: theme.statusSuccess
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.Bold
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Button {
                                        text: modal.isSubmittingPassword ? "Updating..." : "Update Password"
                                        isCompact: true
                                        isPrimary: true
                                        isFlat: true
                                        customHeight: 28
                                        enabled: !modal.isSubmittingPassword
                                        onClicked: submitPasswordChange()
                                    }

                                    Button {
                                        text: "Cancel"
                                        isCompact: true
                                        customHeight: 28
                                        enabled: !modal.isSubmittingPassword
                                        onClicked: {
                                            modal.isChangingPassword = false;
                                            modal.passwordChangeError = "";
                                            currentPassField.text = "";
                                            newPassField.text = "";
                                            confirmPassField.text = "";
                                        }
                                    }
                                }
                            }

                            // Subtle Divider
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            // 4. DANGER ACTION: DELETE ACCOUNT
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                // Default Row (when not confirming)
                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: !modal.isConfirmingDelete
                                    spacing: 8

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            text: "Delete Account"
                                            color: theme.statusDanger
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeSmall
                                            font.weight: Font.DemiBold
                                        }

                                        Text {
                                            text: modal.accountStore.accounts.length <= 1 ? "Cannot delete the only account in your wallet" : "Remove \"" + modal.accountStore.activeAccountName + "\" from this device"
                                            color: theme.textMuted
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Button {
                                        text: "Delete"
                                        isCompact: true
                                        isDestructive: true
                                        customHeight: 26
                                        customWidth: 78
                                        enabled: modal.accountStore.accounts.length > 1
                                        onClicked: {
                                            modal.deleteError = "";
                                            modal.isConfirmingDelete = true;
                                        }
                                    }
                                }

                                // Expandable Confirmation Panel
                                Rectangle {
                                    Layout.fillWidth: true
                                    visible: modal.isConfirmingDelete
                                    implicitHeight: confirmDeleteCol.implicitHeight + 16
                                    radius: theme.radiusSmall
                                    color: Qt.rgba(theme.statusDanger.r, theme.statusDanger.g, theme.statusDanger.b, 0.10)
                                    border.color: "transparent"
                                    border.width: 0

                                    ColumnLayout {
                                        id: confirmDeleteCol
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Text {
                                                text: "Confirm Account Deletion"
                                                color: theme.statusDanger
                                                font.family: theme.fontFamily
                                                font.pixelSize: theme.fontSizeSmall
                                                font.weight: Font.Bold
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: "Are you sure you want to remove \"" + modal.accountStore.activeAccountName + "\" from your active wallet list? Any unspent funds remain safe on-chain and can be recovered anytime using your master seed phrase."
                                            color: theme.textPrimary
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                            wrapMode: Text.WordWrap
                                        }

                                        Text {
                                            visible: modal.deleteError.length > 0
                                            Layout.fillWidth: true
                                            text: modal.deleteError
                                            color: theme.statusDanger
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                            wrapMode: Text.WordWrap
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Button {
                                                text: "Yes, Delete Account"
                                                isCompact: true
                                                isDestructive: true
                                                customHeight: 28
                                                onClicked: {
                                                    if (!modal.accountStore.activeAccount)
                                                        return;
                                                    var targetId = modal.accountStore.activeAccount.account_id;
                                                    modal.accountStore.deleteAccount(targetId, function (res) {
                                                        if (res && res.ok) {
                                                            modal.isConfirmingDelete = false;
                                                            modal.deleteError = "";
                                                            modal.close();
                                                        } else {
                                                            modal.deleteError = (res && res.error) ? res.error : "Failed to delete account";
                                                        }
                                                    });
                                                }
                                            }

                                            Button {
                                                text: "Cancel"
                                                isCompact: true
                                                customHeight: 28
                                                onClicked: {
                                                    modal.isConfirmingDelete = false;
                                                    modal.deleteError = "";
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // CARD 2: CONNECTED dAPPS & PERMISSIONS
                    Card {
                        Layout.fillWidth: true
                        title: "Connected dApps & Permissions"

                        ColumnLayout {
                            width: parent.width
                            spacing: 10

                            // Active Sessions List
                            Repeater {
                                model: modal.connectedSessions || []

                                delegate: Rectangle {
                                    id: sessionCard
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: sessionCardCol.implicitHeight + 20
                                    radius: theme.radiusSmall
                                    color: theme.bgSurfaceSubtle
                                    border.color: "transparent"
                                    border.width: 0

                                    ColumnLayout {
                                        id: sessionCardCol
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Rectangle {
                                                width: 6
                                                height: 6
                                                radius: 3
                                                color: theme.statusSuccess
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1

                                                RowLayout {
                                                    spacing: 6
                                                    Text {
                                                        text: sessionCard.modelData.caller_identity || "External dApp"
                                                        color: theme.textPrimary
                                                        font.family: theme.fontFamily
                                                        font.pixelSize: theme.fontSizeSmall
                                                        font.weight: Font.DemiBold
                                                    }
                                                    Text {
                                                        visible: !!sessionCard.modelData.proof_only
                                                        text: "PROOF ONLY"
                                                        color: theme.statusSuccess
                                                        font.family: theme.fontMono
                                                        font.pixelSize: theme.fontSizeTiny
                                                        font.weight: Font.Bold
                                                    }
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: "Session: " + (sessionCard.modelData.session_id ? sessionCard.modelData.session_id : "active")
                                                    color: theme.textMuted
                                                    font.family: theme.fontMono
                                                    font.pixelSize: theme.fontSizeTiny
                                                    elide: Text.ElideMiddle
                                                }
                                            }

                                            Button {
                                                text: "Disconnect"
                                                isCompact: true
                                                isDestructive: true
                                                isFlat: true
                                                customHeight: 24
                                                customWidth: 78
                                                onClicked: modal.revokeDApp(sessionCard.modelData.session_id)
                                            }
                                        }

                                        Rectangle {
                                            visible: Array.isArray(sessionCard.modelData.capabilities) && sessionCard.modelData.capabilities.length > 0
                                            Layout.fillWidth: true
                                            implicitHeight: 1
                                            color: theme.borderSubtle
                                        }

                                        // Legible per-capability permissions with individual Revoke buttons
                                        Repeater {
                                            model: Array.isArray(sessionCard.modelData.capabilities) ? sessionCard.modelData.capabilities : []

                                            delegate: RowLayout {
                                                id: capRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 8

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 2

                                                    RowLayout {
                                                        spacing: 6

                                                        Text {
                                                            text: {
                                                                var cat = capRow.modelData.category || "";
                                                                if (cat === "proof")
                                                                    return "PROOF ONLY";
                                                                if (cat === "nft")
                                                                    return "NFT";
                                                                if (cat === "identity")
                                                                    return "IDENTITY";
                                                                return "ACCOUNT";
                                                            }
                                                            color: {
                                                                var cat = capRow.modelData.category || "";
                                                                if (cat === "proof")
                                                                    return theme.statusSuccess;
                                                                if (cat === "nft")
                                                                    return theme.statusShielded;
                                                                if (cat === "identity")
                                                                    return theme.accentCyan;
                                                                return theme.statusPublic;
                                                            }
                                                            font.family: theme.fontMono
                                                            font.pixelSize: theme.fontSizeTiny
                                                            font.weight: Font.Bold
                                                        }

                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: capRow.modelData.label || capRow.modelData.kind || "Permission"
                                                            color: theme.textPrimary
                                                            font.family: theme.fontFamily
                                                            font.pixelSize: theme.fontSizeTiny
                                                            font.weight: Font.DemiBold
                                                            elide: Text.ElideRight
                                                        }
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: capRow.modelData.disclosure || ""
                                                        color: theme.textMuted
                                                        font.family: theme.fontFamily
                                                        font.pixelSize: theme.fontSizeTiny
                                                        wrapMode: Text.WordWrap
                                                    }
                                                }

                                                Button {
                                                    text: "Revoke"
                                                    isCompact: true
                                                    customHeight: 24
                                                    customWidth: 64
                                                    onClicked: modal.revokeCapability(sessionCard.modelData.session_id, capRow.modelData.account_id || "", capRow.modelData.kind)
                                                }
                                            }
                                        }

                                        Text {
                                            visible: !Array.isArray(sessionCard.modelData.capabilities) || sessionCard.modelData.capabilities.length === 0
                                            Layout.fillWidth: true
                                            text: "No capabilities granted in this session yet."
                                            color: theme.textMuted
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                        }
                                    }
                                }
                            }

                            // Empty State if no dApps
                            Text {
                                visible: !modal.connectedSessions || modal.connectedSessions.length === 0
                                Layout.fillWidth: true
                                text: modal.isLoadingSessions ? "Loading connected sessions..." : "No external dApps currently connected"
                                color: theme.textMuted
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }

                    // CARD 3: STORAGE LOCATION & BACKUP DATA
                    Card {
                        Layout.fillWidth: true
                        title: "Storage Location & Backup Data"

                        ColumnLayout {
                            width: parent.width
                            spacing: 10

                            // Keystore Directory Path
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    text: "LOCAL KEYSTORE PATH"
                                    color: theme.textSecondary
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 36
                                        radius: theme.radiusSmall
                                        color: theme.bgSurfaceSubtle
                                        border.color: "transparent"
                                        border.width: 0

                                        Text {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            verticalAlignment: Text.AlignVCenter
                                            text: modal.bridge.dataDir
                                            color: theme.textPrimary
                                            font.family: theme.fontMono
                                            font.pixelSize: theme.fontSizeSmall
                                            elide: Text.ElideMiddle
                                        }
                                    }

                                    Button {
                                        text: modal.storageCopyStatus.length > 0 ? modal.storageCopyStatus : "Copy Path"
                                        isCompact: true
                                        isPrimary: modal.storageCopyStatus.length > 0
                                        isFlat: true
                                        customHeight: 36
                                        customWidth: 78
                                        onClicked: {
                                            copyHelper.text = modal.bridge.dataDir;
                                            copyHelper.selectAll();
                                            copyHelper.copy();
                                            modal.storageCopyStatus = "Copied!";
                                            storageCopyTimer.restart();
                                        }
                                    }
                                }
                            }

                            // Files breakdown (Vertical column to prevent text overflow)
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 36
                                    radius: theme.radiusSmall
                                    color: theme.bgSurfaceSubtle
                                    border.color: "transparent"
                                    border.width: 0

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        spacing: 8

                                        Text {
                                            text: "wallet_storage.json"
                                            color: theme.textPrimary
                                            font.family: theme.fontMono
                                            font.pixelSize: theme.fontSizeSmall
                                            font.weight: Font.Medium
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            text: "Encrypted Keystore"
                                            color: theme.textMuted
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 36
                                    radius: theme.radiusSmall
                                    color: theme.bgSurfaceSubtle
                                    border.color: "transparent"
                                    border.width: 0

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        spacing: 8

                                        Text {
                                            text: "wallet_config.json"
                                            color: theme.textPrimary
                                            font.family: theme.fontMono
                                            font.pixelSize: theme.fontSizeSmall
                                            font.weight: Font.Medium
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            text: "Chain Settings"
                                            color: theme.textMuted
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                        }
                                    }
                                }
                            }

                            // Recovery Phrase Backup Section
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: seedBackupRow.implicitHeight + 16
                                radius: theme.radiusSmall
                                color: modal.bridge.hasSeedVault && !modal.bridge.seedBackedUp ? Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.10) : theme.bgSurfaceSubtle
                                border.color: modal.bridge.hasSeedVault && !modal.bridge.seedBackedUp ? Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.35) : "transparent"
                                border.width: modal.bridge.hasSeedVault && !modal.bridge.seedBackedUp ? 1 : 0

                                RowLayout {
                                    id: seedBackupRow
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 10

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 3

                                        RowLayout {
                                            spacing: 6

                                            Text {
                                                text: "Recovery Phrase"
                                                color: theme.textPrimary
                                                font.family: theme.fontFamily
                                                font.pixelSize: theme.fontSizeSmall
                                                font.weight: Font.DemiBold
                                            }

                                            Rectangle {
                                                implicitWidth: seedBadgeText.implicitWidth + 10
                                                implicitHeight: 18
                                                radius: theme.radiusTiny
                                                color: {
                                                    if (!modal.bridge.hasSeedVault)
                                                        return theme.bgSurfaceElevated;
                                                    return modal.bridge.seedBackedUp ? Qt.rgba(theme.statusSuccess.r, theme.statusSuccess.g, theme.statusSuccess.b, 0.16) : Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.20);
                                                }

                                                Text {
                                                    id: seedBadgeText
                                                    anchors.centerIn: parent
                                                    text: !modal.bridge.hasSeedVault ? "Legacy" : (modal.bridge.seedBackedUp ? "Backed up" : "Not backed up yet")
                                                    color: !modal.bridge.hasSeedVault ? theme.textMuted : (modal.bridge.seedBackedUp ? theme.statusSuccess : theme.accentOrange)
                                                    font.family: theme.fontMono
                                                    font.pixelSize: theme.fontSizeTiny
                                                    font.weight: Font.Medium
                                                }
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: !modal.bridge.hasSeedVault ? "Created before encrypted phrase storage; back up wallet_storage.json offline." : (modal.bridge.seedBackedUp ? "View your encrypted recovery phrase with your master password." : "Your recovery phrase has not been marked as backed up yet.")
                                            color: theme.textMuted
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                            wrapMode: Text.WordWrap
                                        }
                                    }

                                    Item {
                                        visible: modal.bridge.hasSeedVault
                                        Layout.alignment: Qt.AlignVCenter
                                        implicitWidth: showSeedText.implicitWidth + 8
                                        implicitHeight: showSeedText.implicitHeight + 8

                                        Text {
                                            id: showSeedText
                                            anchors.centerIn: parent
                                            text: modal.bridge.seedBackedUp ? "Show Seed" : "Back Up"
                                            color: !modal.bridge.seedBackedUp ? (showSeedMouse.containsMouse ? theme.textPrimary : theme.accentOrange) : (showSeedMouse.containsMouse ? theme.textPrimary : theme.statusPublic)
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeSmall
                                            font.underline: showSeedMouse.containsMouse
                                        }

                                        MouseArea {
                                            id: showSeedMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                modal.close();
                                                modal.openRevealSeedModal();
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                text: "To back up your wallet, safely copy wallet_storage.json or back up your recovery phrase offline."
                                color: theme.textMuted
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // CARD 4: NFT MEDIA & PRIVACY
                    Card {
                        Layout.fillWidth: true
                        visible: modal.nftStore !== null
                        title: "NFT Media & Privacy"

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 4
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 3
                                    Layout.fillHeight: true
                                    radius: 1.5
                                    color: theme.textMuted
                                }

                                Text {
                                    id: disclosureText
                                    Layout.fillWidth: true
                                    text: modal.nftStore ? modal.nftStore.mediaDisclosureText : ""
                                    color: theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: Text.WordWrap
                                }
                            }

                            // Subtle Divider
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: "Centralized Media (Public Accounts)"
                                        color: theme.textPrimary
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Allow HTTP/HTTPS metadata & artwork fetches on public accounts"
                                        color: theme.textMuted
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeTiny
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                SegmentedBar {
                                    TabButton {
                                        text: "Enabled"
                                        isActive: !!(modal.nftStore && modal.nftStore.centralizedMediaEnabled)
                                        onClicked: {
                                            if (!modal.nftStore)
                                                return;
                                            modal.mediaPolicyError = "";
                                            modal.nftStore.updateMediaPolicy(true, modal.nftStore.allowCentralizedMediaForPrivate, storageApiUrlInput.text.trim(), function (res) {
                                                modal.mediaPolicyStatus = (res && res.ok) ? "Saved" : "";
                                                if (res && !res.ok)
                                                    modal.mediaPolicyError = res.error || "Failed to save policy";
                                            });
                                        }
                                    }

                                    TabButton {
                                        text: "Disabled"
                                        isActive: !!(modal.nftStore && !modal.nftStore.centralizedMediaEnabled)
                                        onClicked: {
                                            if (!modal.nftStore)
                                                return;
                                            modal.mediaPolicyError = "";
                                            modal.nftStore.updateMediaPolicy(false, false, storageApiUrlInput.text.trim(), function (res) {
                                                modal.mediaPolicyStatus = (res && res.ok) ? "Saved" : "";
                                                if (res && !res.ok)
                                                    modal.mediaPolicyError = res.error || "Failed to save policy";
                                            });
                                        }
                                    }
                                }
                            }

                            // Subtle Divider
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                opacity: (modal.nftStore && modal.nftStore.centralizedMediaEnabled) ? 1.0 : 0.45

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: "Centralized Media (Private Accounts)"
                                        color: (modal.nftStore && modal.nftStore.allowCentralizedMediaForPrivate) ? theme.accentOrange : theme.textPrimary
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Never contact centralized hosts for Private accounts unless explicitly opted in"
                                        color: theme.textMuted
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeTiny
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                SegmentedBar {
                                    enabled: !!(modal.nftStore && modal.nftStore.centralizedMediaEnabled)

                                    TabButton {
                                        text: "Blocked"
                                        isActive: !(modal.nftStore && modal.nftStore.allowCentralizedMediaForPrivate)
                                        onClicked: {
                                            if (!modal.nftStore)
                                                return;
                                            modal.mediaPolicyError = "";
                                            modal.nftStore.updateMediaPolicy(modal.nftStore.centralizedMediaEnabled, false, storageApiUrlInput.text.trim(), function (res) {
                                                modal.mediaPolicyStatus = (res && res.ok) ? "Saved" : "";
                                                if (res && !res.ok)
                                                    modal.mediaPolicyError = res.error || "Failed to save policy";
                                            });
                                        }
                                    }

                                    TabButton {
                                        text: "Opt-In"
                                        isDestructive: true
                                        isActive: !!(modal.nftStore && modal.nftStore.allowCentralizedMediaForPrivate)
                                        onClicked: {
                                            if (!modal.nftStore || !modal.nftStore.centralizedMediaEnabled)
                                                return;
                                            modal.mediaPolicyError = "";
                                            modal.nftStore.updateMediaPolicy(true, true, storageApiUrlInput.text.trim(), function (res) {
                                                modal.mediaPolicyStatus = (res && res.ok) ? "Saved" : "";
                                                if (res && !res.ok)
                                                    modal.mediaPolicyError = res.error || "Failed to save policy";
                                            });
                                        }
                                    }
                                }
                            }

                            // Subtle Divider
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    text: "LOGOS STORAGE REST ENDPOINT"
                                    color: theme.textSecondary
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    TextField {
                                        id: storageApiUrlInput
                                        Layout.fillWidth: true
                                        placeholder: "http://127.0.0.1:8080"
                                    }

                                    Button {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: (modal.nftStore && modal.nftStore.isSavingMediaPolicy) ? "Saving..." : "Save"
                                        isPrimary: true
                                        isCompact: true
                                        isFlat: true
                                        customHeight: 36
                                        enabled: !(modal.nftStore && modal.nftStore.isSavingMediaPolicy)
                                        onClicked: {
                                            if (!modal.nftStore)
                                                return;
                                            modal.mediaPolicyError = "";
                                            modal.nftStore.updateMediaPolicy(modal.nftStore.centralizedMediaEnabled, modal.nftStore.allowCentralizedMediaForPrivate, storageApiUrlInput.text.trim(), function (res) {
                                                if (res && res.ok) {
                                                    modal.mediaPolicyStatus = "Saved";
                                                } else {
                                                    modal.mediaPolicyStatus = "";
                                                    modal.mediaPolicyError = (res && res.error) ? String(res.error) : "Invalid Logos Storage URL";
                                                }
                                            });
                                        }
                                    }
                                }
                            }

                            // Subtle Divider
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: theme.borderSubtle
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Limits: 1 MiB JSON metadata • 16 MiB media assets. Assets exceeding limits or blocked by policy still show collection and token IDs."
                                color: theme.textMuted
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WordWrap
                            }

                            Text {
                                visible: modal.mediaPolicyError.length > 0
                                Layout.fillWidth: true
                                text: modal.mediaPolicyError
                                color: theme.statusDanger
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                wrapMode: Text.WordWrap
                            }

                            Text {
                                visible: modal.mediaPolicyStatus.length > 0
                                text: modal.mediaPolicyStatus
                                color: theme.statusSuccess
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }

            // STATIC VIEWPORT SCROLLBAR TRACK & THUMB
            Rectangle {
                id: scrollTrack
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 2
                anchors.bottomMargin: 2
                width: 4
                radius: 2
                color: theme.bgSurfaceSubtle
                visible: flickable.visibleArea.heightRatio < 1.0
                z: 20

                Rectangle {
                    id: scrollThumb
                    width: parent.width
                    height: Math.max(30, flickable.visibleArea.heightRatio * scrollTrack.height)
                    y: flickable.visibleArea.yPosition * scrollTrack.height
                    radius: 2
                    color: theme.textPrimary
                }

                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    onPositionChanged: mouse => {
                        if (pressed) {
                            var maxRatio = 1.0 - flickable.visibleArea.heightRatio;
                            var ratio = Math.max(0, Math.min(maxRatio, (mouse.y - scrollThumb.height / 2) / scrollTrack.height));
                            var maxScroll = Math.max(0, flickable.contentHeight - flickable.height);
                            flickable.contentY = (ratio / maxRatio) * maxScroll;
                        }
                    }
                    onPressed: mouse => {
                        var maxRatio = 1.0 - flickable.visibleArea.heightRatio;
                        var ratio = Math.max(0, Math.min(maxRatio, (mouse.y - scrollThumb.height / 2) / scrollTrack.height));
                        var maxScroll = Math.max(0, flickable.contentHeight - flickable.height);
                        flickable.contentY = (ratio / maxRatio) * maxScroll;
                    }
                }
            }
        }

        // STATIC MODAL FOOTER ACTIONS
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: "Restore from Seed"
                isCompact: true
                onClicked: {
                    modal.close();
                    modal.openRestoreWalletModal();
                }
            }

            Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: "Lock Vault"
                isCompact: true
                isDestructive: true
                onClicked: {
                    modal.close();
                    modal.bridge.invoke("lockWallet", []);
                }
            }
        }
    }
}
