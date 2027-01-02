import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: "Manage NFT Holdings"
    subtitle: "Claim from a verified mint collection, initialize a holding slot, or track a custom NFT program"
    dialogWidth: 560
    dialogHeight: Math.min(680, Math.ceil(setupCol.implicitHeight + modal.chromeHeight))

    required property var nftStore
    required property var accountStore

    property string activeTab: "claim" // "claim" | "init" | "program"
    property string errorMessage: ""
    property string statusMessage: ""
    property var selectedCollection: null
    property bool useActiveHoldingSlot: false
    property bool activePublicSlotOccupied: false
    property bool isCheckingActiveSlot: false
    property string _checkedSlotAccountId: ""
    property bool isInspecting: false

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

    Theme {
        id: theme
    }

    readonly property var publicAccounts: {
        var list = (accountStore && Array.isArray(accountStore.accounts)) ? accountStore.accounts : [];
        var out = [];
        for (var i = 0; i < list.length; i++) {
            var a = list[i];
            if (a && a.account_id && !(a.is_private === true || a.privacy === "private")) {
                out.push(a);
            }
        }
        return out;
    }

    readonly property var effectivePayerAccount: {
        var minNeed = selectedCollection ? Number(selectedCollection.price || 0) : 0;
        var active = accountStore ? accountStore.activeAccount : null;
        if (active && active.account_id && !(active.is_private === true || active.privacy === "private")) {
            var activeBal = Number(active.balance || 0);
            if (activeBal > 0 && activeBal >= minNeed)
                return active;
        }
        for (var i = 0; i < publicAccounts.length; i++) {
            var bal = Number(publicAccounts[i].balance || 0);
            if (bal > 0 && bal >= minNeed)
                return publicAccounts[i];
        }
        for (var j = 0; j < publicAccounts.length; j++) {
            if (Number(publicAccounts[j].balance || 0) > 0)
                return publicAccounts[j];
        }
        if (active && active.account_id && !(active.is_private === true || active.privacy === "private"))
            return active;
        return publicAccounts.length > 0 ? publicAccounts[0] : null;
    }

    readonly property bool payerDiffersFromActive: {
        var active = accountStore ? accountStore.activeAccount : null;
        return !!(effectivePayerAccount && active && active.account_id && String(effectivePayerAccount.account_id) !== String(active.account_id));
    }

    readonly property bool activeIsShielded: {
        var active = accountStore ? accountStore.activeAccount : null;
        return !!(active && (active.is_private === true || active.privacy === "private"));
    }

    readonly property bool canClaimSelected: {
        if (!selectedCollection || !effectivePayerAccount)
            return false;
        if (modal.isCheckingActiveSlot)
            return false;
        if (selectedCollection.is_sold_out || selectedCollection.is_minter_only)
            return false;
        if (nftStore && nftStore.isSubmitting)
            return false;
        return true;
    }

    function checkActiveHoldingSlot() {
        var active = accountStore ? accountStore.activeAccount : null;
        if (modal.activeIsShielded || !active || !active.account_id || !modal.nftStore || !modal.nftStore.bridge) {
            modal.isCheckingActiveSlot = false;
            modal.activePublicSlotOccupied = false;
            modal.useActiveHoldingSlot = false;
            modal._checkedSlotAccountId = "";
            return;
        }
        var targetId = String(active.account_id);
        modal._checkedSlotAccountId = targetId;
        modal.isCheckingActiveSlot = true;
        modal.nftStore.bridge.invoke("listNfts", [targetId, true], function (res) {
            if (modal._checkedSlotAccountId !== targetId)
                return;
            modal.isCheckingActiveSlot = false;
            if (res && res.ok && Array.isArray(res.nfts)) {
                modal.activePublicSlotOccupied = res.nfts.length > 0;
                modal.useActiveHoldingSlot = !modal.activePublicSlotOccupied;
            } else {
                modal.activePublicSlotOccupied = false;
                modal.useActiveHoldingSlot = false;
            }
        });
    }

    function openOnTab(tabName) {
        modal.activeTab = (tabName === "claim" || tabName === "init" || tabName === "program") ? tabName : "init";
        var wasVisible = modal.visible;
        open();
        if (modal.activeTab === "claim") {
            if (wasVisible)
                modal.checkActiveHoldingSlot();
            if (modal.nftStore) {
                modal.nftStore.refreshMintCollections(function () {
                    if (!modal.selectedCollection && modal.nftStore.mintCollections && modal.nftStore.mintCollections.length > 0) {
                        modal.selectedCollection = modal.nftStore.mintCollections[0];
                    }
                });
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            modal.errorMessage = "";
            modal.statusMessage = "";
            modal.isInspecting = false;
            modal.useActiveHoldingSlot = false;
            modal.activePublicSlotOccupied = false;
            modal.isCheckingActiveSlot = false;
            defInput.text = "";
            programOverrideInput.text = "";
            customProgInput.text = "";
            inspectInput.text = "";
            promptInput.text = "";
            if (modal.activeTab === "claim") {
                modal.checkActiveHoldingSlot();
                if (modal.nftStore && modal.nftStore.mintCollections && modal.nftStore.mintCollections.length > 0 && !modal.selectedCollection) {
                    modal.selectedCollection = modal.nftStore.mintCollections[0];
                }
            }
        }
    }

    function formatPrice(priceStr) {
        var s = String(priceStr || "0").trim();
        if (s === "" || s === "0")
            return "FREE";
        return s + " units";
    }

    function inspectCustomCollection() {
        var target = inspectInput.text.trim();
        if (!target) {
            modal.errorMessage = "Enter a collection config or known definition ID.";
            return;
        }
        modal.errorMessage = "";
        modal.isInspecting = true;
        modal.nftStore.inspectMintCollection(target, function (res) {
            modal.isInspecting = false;
            if (res && res.ok && res.config_id) {
                modal.selectedCollection = res;
            } else {
                modal.errorMessage = modal.nftStore.formatError(res && res.error, "Collection verification failed.");
            }
        });
    }

    function submitClaim() {
        if (!modal.selectedCollection) {
            modal.errorMessage = "Select or inspect a verified collection first.";
            return;
        }
        if (!modal.effectivePayerAccount || !modal.effectivePayerAccount.account_id) {
            modal.errorMessage = "A Public account is required to pay and claim.";
            return;
        }
        if (modal.selectedCollection.is_minter_only) {
            modal.errorMessage = "Only this collection's minter can distribute its copies.";
            return;
        }
        if (modal.selectedCollection.is_sold_out) {
            modal.errorMessage = "All copies in this collection have been claimed.";
            return;
        }
        var promptStr = modal.selectedCollection.requires_prompt ? promptInput.text.trim() : "";
        if (modal.selectedCollection.requires_prompt && promptStr.length === 0) {
            modal.errorMessage = "Enter a prompt (1-120 plain characters) for this collection.";
            return;
        }
        var holdingId = "";
        if (modal.useActiveHoldingSlot && !modal.activeIsShielded && !modal.activePublicSlotOccupied && accountStore && accountStore.activeAccount) {
            holdingId = String(accountStore.activeAccount.account_id);
        }
        modal.errorMessage = "";
        modal.statusMessage = "Submitting NFT claim transaction...";
        modal.nftStore.claimMintedNft(modal.selectedCollection.config_id, modal.selectedCollection.name || "", modal.effectivePayerAccount.account_id, holdingId, promptStr, function (doneRes) {
            modal.statusMessage = "";
            if (doneRes && doneRes.ok) {
                modal.close();
            } else {
                modal.errorMessage = modal.nftStore.formatError(doneRes && doneRes.error, "NFT claim failed");
            }
        });
    }

    function submitInitHolding() {
        var acc = accountStore ? accountStore.activeAccount : null;
        if (!acc || !acc.account_id) {
            modal.errorMessage = "No active account selected.";
            return;
        }
        var defId = defInput.text.trim();
        if (!defId) {
            modal.errorMessage = "Collection Definition ID is required.";
            return;
        }
        modal.errorMessage = "";
        modal.statusMessage = "Submitting InitializeHolding transaction...";
        nftStore.initializeNftHolding(acc.account_id, !!(acc.is_private === true || acc.privacy === "private"), defId, programOverrideInput.text.trim(), function (res) {
            modal.statusMessage = "";
            if (res && res.ok) {
                modal.close();
            } else {
                modal.errorMessage = modal.nftStore.formatError(res && res.error, "Failed to initialize holding");
            }
        });
    }

    function submitRegisterProgram() {
        var prog = customProgInput.text.trim();
        if (!prog) {
            modal.errorMessage = "NFT Program AccountId is required.";
            return;
        }
        modal.errorMessage = "";
        nftStore.registerNftProgram(prog, function (res) {
            if (res && res.ok) {
                modal.close();
            } else {
                modal.errorMessage = modal.nftStore.formatError(res && res.error, "Failed to register NFT program");
            }
        });
    }

    ColumnLayout {
        id: setupCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 12

        // SECTION 1: TAB SWITCHER & PRIMARY INPUT
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: modal.activeTab === "claim" ? "MINT COLLECTION" : (modal.activeTab === "init" ? "HOLDING SPECIFICATION" : "PROGRAM TRACKING")
                    color: theme.textMuted
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.DemiBold
                }

                Item {
                    Layout.fillWidth: true
                }

                SegmentedBar {
                    TabButton {
                        text: "Claim"
                        isActive: modal.activeTab === "claim"
                        onClicked: {
                            modal.activeTab = "claim";
                            modal.errorMessage = "";
                            modal.checkActiveHoldingSlot();
                            if (modal.nftStore)
                                modal.nftStore.refreshMintCollections();
                        }
                    }

                    TabButton {
                        text: "Initialize"
                        isActive: modal.activeTab === "init"
                        onClicked: {
                            modal.activeTab = "init";
                            modal.errorMessage = "";
                        }
                    }

                    TabButton {
                        text: "Program"
                        isActive: modal.activeTab === "program"
                        onClicked: {
                            modal.activeTab = "program";
                            modal.errorMessage = "";
                        }
                    }
                }
            }

            // Known collections selector (Claim tab)
            Text {
                visible: modal.activeTab === "claim" && modal.nftStore && modal.nftStore.isLoadingMintCollections
                text: "Loading verified collections from testnet..."
                color: theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeTiny
            }

            Flow {
                visible: modal.activeTab === "claim" && modal.nftStore && Array.isArray(modal.nftStore.mintCollections) && modal.nftStore.mintCollections.length > 0
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: (modal.nftStore && Array.isArray(modal.nftStore.mintCollections)) ? modal.nftStore.mintCollections : []
                    delegate: Rectangle {
                        readonly property bool isSelected: !!(modal.selectedCollection && modal.selectedCollection.config_id === modelData.config_id)
                        implicitWidth: chipCol.implicitWidth + 20
                        implicitHeight: chipCol.implicitHeight + 14
                        radius: theme.radiusSmall
                        color: isSelected ? theme.bgSurfaceElevated : theme.bgSurface
                        border.width: 1
                        border.color: isSelected ? theme.borderActive : theme.borderSubtle

                        ColumnLayout {
                            id: chipCol
                            anchors.centerIn: parent
                            spacing: 2

                            RowLayout {
                                spacing: 6

                                Text {
                                    text: modelData.name || "Collection"
                                    textFormat: Text.PlainText
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: String(modelData.version || "").toUpperCase()
                                    textFormat: Text.PlainText
                                    color: theme.accentCyan
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.Bold
                                }
                            }

                            Text {
                                text: modelData.minted + "/" + modelData.copies + " • " + (modelData.is_sold_out ? "SOLD OUT" : (modelData.is_minter_only ? "MINTER ONLY" : modal.formatPrice(modelData.price)))
                                textFormat: Text.PlainText
                                color: (modelData.is_sold_out || modelData.is_minter_only) ? theme.accentOrange : theme.textSecondary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                modal.selectedCollection = modelData;
                                modal.errorMessage = "";
                                promptInput.text = "";
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                visible: modal.activeTab === "claim"
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: "CUSTOM CONFIG OR DEFINITION ID"
                    color: theme.textMuted
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.DemiBold
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TextField {
                        id: inspectInput
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        useSurfaceFill: true
                        placeholder: "Base58 mint config AccountId..."
                        onAccepted: modal.inspectCustomCollection()
                    }

                    Button {
                        Layout.alignment: Qt.AlignVCenter
                        text: modal.isInspecting ? "Checking..." : "Inspect"
                        isFlat: true
                        isCompact: true
                        enabled: !modal.isInspecting
                        onClicked: modal.inspectCustomCollection()
                    }
                }
            }

            TextField {
                id: defInput
                visible: modal.activeTab === "init"
                Layout.fillWidth: true
                useSurfaceFill: true
                label: "COLLECTION DEFINITION ID"
                placeholder: "Base58 NFT Definition AccountId..."
                onAccepted: modal.submitInitHolding()
            }

            TextField {
                id: customProgInput
                visible: modal.activeTab === "program"
                Layout.fillWidth: true
                useSurfaceFill: true
                label: "CUSTOM LEZ v0.4 NFT PROGRAM ID"
                placeholder: "Base58 deployed programs/nft AccountId..."
                onAccepted: modal.submitRegisterProgram()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        // SECTION 2: DETAILS / TARGET ACCOUNT
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            spacing: 8

            Text {
                text: modal.activeTab === "claim" ? "VERIFIED COLLECTION & CLAIM SLOT" : (modal.activeTab === "init" ? "TARGET ACCOUNT & PROGRAM" : "TRACKED NFT PROGRAMS")
                color: theme.textMuted
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                font.weight: Font.DemiBold
            }

            // Selected collection summary (Claim tab)
            ColumnLayout {
                visible: modal.activeTab === "claim" && !!modal.selectedCollection
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: modal.selectedCollection ? modal.selectedCollection.name : ""
                        textFormat: Text.PlainText
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeBody
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }

                    Text {
                        text: modal.selectedCollection ? modal.formatPrice(modal.selectedCollection.price) : ""
                        textFormat: Text.PlainText
                        color: (modal.selectedCollection && modal.selectedCollection.price === "0") ? theme.statusSuccess : theme.accentOrange
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        font.weight: Font.Bold
                    }
                }

                Text {
                    visible: !!(modal.selectedCollection && modal.selectedCollection.description)
                    Layout.fillWidth: true
                    text: modal.selectedCollection ? modal.selectedCollection.description : ""
                    textFormat: Text.PlainText
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: modal.selectedCollection ? ("Claimed: " + modal.selectedCollection.minted + " / " + modal.selectedCollection.copies + "  •  Remaining: " + modal.selectedCollection.remaining + "  •  Version: " + String(modal.selectedCollection.version || "").toUpperCase()) : ""
                    textFormat: Text.PlainText
                    color: theme.textMuted
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                }

                Text {
                    visible: !!(modal.selectedCollection && modal.selectedCollection.is_minter_only)
                    Layout.fillWidth: true
                    text: "This collection can only be distributed by its minter authority."
                    color: theme.accentOrange
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                visible: modal.activeTab === "claim" && !modal.selectedCollection
                Layout.fillWidth: true
                text: "Select a verified collection above or paste a mint config ID and click Inspect."
                color: theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeTiny
                wrapMode: Text.WordWrap
            }

            TextField {
                id: promptInput
                visible: modal.activeTab === "claim" && !!(modal.selectedCollection && modal.selectedCollection.requires_prompt)
                Layout.fillWidth: true
                useSurfaceFill: true
                label: "UNIQUE PROMPT (1-120 PLAIN CHARACTERS)"
                placeholder: "e.g. cyber wizard with golden crown"
                onAccepted: modal.submitClaim()
            }

            RowLayout {
                visible: modal.activeTab === "claim"
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: modal.effectivePayerAccount ? theme.statusPublic : theme.statusDanger
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        if (!modal.effectivePayerAccount)
                            return "No Public account available. Create a Public account first.";
                        var prefix = (modal.activeIsShielded || modal.payerDiffersFromActive) ? "Payer (funded Public): " : "Payer (Public): ";
                        return prefix + modal.effectivePayerAccount.account_id;
                    }
                    textFormat: Text.PlainText
                    color: modal.effectivePayerAccount ? theme.textSecondary : theme.statusDanger
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    elide: Text.ElideMiddle
                }
            }

            Text {
                visible: modal.activeTab === "claim" && modal.activeIsShielded
                Layout.fillWidth: true
                text: "Mint claims execute publicly. You can transfer the claimed NFT to your Shielded account afterward."
                color: theme.textMuted
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeTiny
                wrapMode: Text.WordWrap
            }

            RowLayout {
                visible: modal.activeTab === "claim"
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: {
                        if (modal.activeIsShielded)
                            return "Holding Slot: Auto-create fresh Public slot (Shielded accounts cannot claim directly)";
                        if (modal.isCheckingActiveSlot)
                            return "Holding Slot: Checking active Public account...";
                        if (modal.activePublicSlotOccupied)
                            return "Holding Slot: Auto-create fresh Public slot (Active account already holds an NFT slot)";
                        var active = modal.accountStore ? modal.accountStore.activeAccount : null;
                        if (modal.useActiveHoldingSlot && active && active.account_id) {
                            var display = active.label ? String(active.label) : (modal.nftStore ? modal.nftStore.shortId(active.account_id) : String(active.account_id));
                            return "Holding Slot: Active Public account (" + display + ")";
                        }
                        return "Holding Slot: Auto-create fresh Public slot";
                    }
                    textFormat: Text.PlainText
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    elide: Text.ElideRight
                }

                Button {
                    visible: !modal.activeIsShielded && !modal.isCheckingActiveSlot && !modal.activePublicSlotOccupied && !!modal.effectivePayerAccount
                    text: modal.useActiveHoldingSlot ? "Use Fresh Slot" : "Use Active Slot"
                    isFlat: true
                    isCompact: true
                    onClicked: modal.useActiveHoldingSlot = !modal.useActiveHoldingSlot
                }
            }

            TextField {
                id: programOverrideInput
                visible: modal.activeTab === "init"
                Layout.fillWidth: true
                useSurfaceFill: true
                label: "NFT PROGRAM ID (OPTIONAL)"
                placeholder: "Defaults to DCRRy1brERFcJyHeUXHi84MLrwBB2gxM53kuT9Wxmw6w"
                onAccepted: modal.submitInitHolding()
            }

            RowLayout {
                visible: modal.activeTab === "init"
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    readonly property var acc: modal.accountStore ? modal.accountStore.activeAccount : null
                    width: 6
                    height: 6
                    radius: 3
                    color: (acc && (acc.is_private === true || acc.privacy === "private")) ? theme.statusShielded : theme.statusPublic
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        var acc = modal.accountStore ? modal.accountStore.activeAccount : null;
                        if (!acc)
                            return "Active Account: None";
                        return "Target (" + ((acc.is_private === true || acc.privacy === "private") ? "Shielded" : "Public") + "): " + acc.account_id;
                    }
                    textFormat: Text.PlainText
                    color: theme.textSecondary
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    elide: Text.ElideMiddle
                }
            }

            Text {
                visible: modal.activeTab === "program"
                Layout.fillWidth: true
                text: (modal.nftStore && modal.nftStore.nftPrograms && modal.nftStore.nftPrograms.length > 0) ? modal.nftStore.nftPrograms.join(", ") : "No custom NFT programs registered."
                textFormat: Text.PlainText
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                wrapMode: Text.WrapAnywhere
            }
        }

        Text {
            visible: modal.errorMessage.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            text: modal.errorMessage
            textFormat: Text.PlainText
            color: theme.statusDanger
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }

        Text {
            visible: modal.statusMessage.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            text: modal.statusMessage
            textFormat: Text.PlainText
            color: theme.accentCyan
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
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
                text: modal.activeTab === "claim" ? ((modal.nftStore && modal.nftStore.isSubmitting) ? "Preparing..." : "Claim NFT") : (modal.activeTab === "init" ? ((modal.nftStore && modal.nftStore.isSubmitting) ? "Submitting..." : "Initialize Holding") : "Save Program")
                isPrimary: true
                isFlat: true
                isCompact: true
                enabled: modal.activeTab === "claim" ? modal.canClaimSelected : !(modal.nftStore && modal.nftStore.isSubmitting)
                onClicked: {
                    if (modal.activeTab === "claim")
                        modal.submitClaim();
                    else if (modal.activeTab === "init")
                        modal.submitInitHolding();
                    else
                        modal.submitRegisterProgram();
                }
            }
        }
    }
}
