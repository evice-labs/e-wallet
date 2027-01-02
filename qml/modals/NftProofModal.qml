import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: "Private Ownership Proof"
    subtitle: "Prove collection membership privately without revealing your account or token ID"
    dialogWidth: 590
    dialogHeight: Math.ceil(proofCol.implicitHeight + 25 + proofFooter.implicitHeight + modal.chromeHeight)

    required property var nftStore

    property string activeTab: "generate" // "generate" | "verify"
    property string errorMessage: ""
    property string statusMessage: ""
    property string copyStatus: ""
    property bool _scrollToBottomPending: false

    function _scrollToBottomNow() {
        var targetY = Math.max(0, proofScroll.contentHeight - proofScroll.height);
        if (proofScroll.contentY < targetY) {
            proofScrollAnim.stop();
            proofScrollAnim.from = proofScroll.contentY;
            proofScrollAnim.to = targetY;
            proofScrollAnim.start();
        }
    }

    function requestScrollToMessages() {
        if (!modal.visible)
            return;
        modal._scrollToBottomPending = true;
        Qt.callLater(function () {
            if (modal._scrollToBottomPending && modal.visible) {
                modal._scrollToBottomNow();
                modal._scrollToBottomPending = false;
            }
        });
    }

    NumberAnimation {
        id: proofScrollAnim
        target: proofScroll
        property: "contentY"
        duration: 180
        easing.type: Easing.OutCubic
    }

    onErrorMessageChanged: {
        if (errorMessage.length > 0) {
            errorMessageTimer.restart();
            modal.requestScrollToMessages();
        } else {
            errorMessageTimer.stop();
            if (statusMessage.length === 0)
                modal._scrollToBottomPending = false;
        }
    }

    onStatusMessageChanged: {
        if (statusMessage.length > 0)
            modal.requestScrollToMessages();
        else if (errorMessage.length === 0)
            modal._scrollToBottomPending = false;
    }

    onVisibleChanged: {
        if (!visible) {
            proofScrollAnim.stop();
            copyResetTimer.stop();
            modal._scrollToBottomPending = false;
        }
    }

    Timer {
        id: errorMessageTimer
        interval: 4000
        repeat: false
        onTriggered: modal.errorMessage = ""
    }
    property bool showAdvanced: false
    property var memberKeyResult: null
    property var generatedProof: null
    property var verifyOutcome: null
    property bool checkLocalRevocations: true

    Theme {
        id: theme
    }

    Timer {
        id: copyResetTimer
        interval: 2200
        onTriggered: modal.copyStatus = ""
    }

    TextInput {
        id: copyHelper
        visible: false
    }

    function copyText(val, label) {
        var str = String(val || "");
        if (!str)
            return;
        copyHelper.text = str;
        copyHelper.selectAll();
        copyHelper.copy();
        modal.copyStatus = label + " copied";
        copyResetTimer.restart();
    }

    function openForCollection(collectionId, programId) {
        modal.activeTab = "generate";
        modal.errorMessage = "";
        modal.statusMessage = "";
        modal.copyStatus = "";
        modal.memberKeyResult = null;
        modal.verifyOutcome = null;
        if (collectionId && String(collectionId).trim().length > 0) {
            collectionInput.text = String(collectionId).trim();
        } else if (modal.nftStore && Array.isArray(modal.nftStore.collections) && modal.nftStore.collections.length > 0) {
            collectionInput.text = String(modal.nftStore.collections[0].definition_id || "");
        } else {
            collectionInput.text = "";
        }
        programInput.text = programId ? String(programId).trim() : "";
        if (!contextInput.text.trim()) {
            contextInput.text = "community-gate-v1";
        }
        if (!validityInput.text.trim()) {
            validityInput.text = "1200";
        }
        proofScroll.contentY = 0;
        open();
    }

    function inspectMemberKey() {
        if (!modal.nftStore)
            return;
        var col = collectionInput.text.trim();
        if (!col) {
            modal.errorMessage = "Select or enter a Collection Definition ID first.";
            return;
        }
        modal.errorMessage = "";
        modal.statusMessage = "Deriving blinded membership key...";
        modal.nftStore.getMembershipPublicKey(col, programInput.text.trim(), function (res) {
            modal.statusMessage = "";
            if (res && res.ok) {
                modal.memberKeyResult = res;
            } else {
                modal.memberKeyResult = null;
                modal.errorMessage = modal.nftStore.formatError(res && res.error, "Failed to derive member key");
            }
        });
    }

    function runGenerateProof() {
        if (!modal.nftStore)
            return;
        var col = collectionInput.text.trim();
        var ctx = contextInput.text.trim();
        var win = parseInt(validityInput.text.trim() || "1200", 10);
        if (!col) {
            modal.errorMessage = "Collection Definition ID is required.";
            return;
        }
        if (!ctx) {
            modal.errorMessage = "Gating context label or 64-char hex is required.";
            return;
        }
        if (isNaN(win) || win <= 0 || win > 7200) {
            modal.errorMessage = "Validity window must be between 1 and 7200 blocks.";
            return;
        }

        var opts = {};
        if (programInput.text.trim().length > 0)
            opts.nft_program_id = programInput.text.trim();
        if (gateAccountInput.text.trim().length > 0)
            opts.gate_account_id = gateAccountInput.text.trim();
        if (gateProgramInput.text.trim().length > 0)
            opts.gate_program_id = gateProgramInput.text.trim();
        if (anchorBlockInput.text.trim().length > 0) {
            var ab = parseInt(anchorBlockInput.text.trim(), 10);
            if (isNaN(ab) || ab < 0) {
                modal.errorMessage = "Anchor block height must be a non-negative integer.";
                return;
            }
            opts.anchor_block_id = ab;
        }

        modal.errorMessage = "";
        modal.statusMessage = "Generating GK-MultiTag zero-knowledge membership proof...";
        modal.nftStore.generateMembershipProof(col, ctx, win, opts, function (res) {
            modal.statusMessage = "";
            if (res && res.ok) {
                modal.generatedProof = res;
                modal.memberKeyResult = {
                    nft_program_id: res.nft_program_id,
                    collection_id: res.collection_id,
                    member_public_key_hex: (res.ring_keys_hex && res.ring_keys_hex.length > 0) ? res.ring_keys_hex[0] : "",
                    current_epoch: Number(res.epoch || 0) + 1
                };
            } else {
                var codePrefix = (res && res.code) ? ("[" + res.code + "] ") : "";
                modal.errorMessage = codePrefix + modal.nftStore.formatError(res && res.error, "Proof generation failed");
            }
        });
    }

    function sendToVerifyTab() {
        if (!modal.generatedProof)
            return;
        verifyPayloadEdit.text = modal.generatedProof.bundle_json ? String(modal.generatedProof.bundle_json) : String(modal.generatedProof.proof_borsh_hex || "");
        verifyCollectionInput.text = String(modal.generatedProof.collection_id || "");
        verifyContextInput.text = modal.generatedProof.context_label ? String(modal.generatedProof.context_label) : String(modal.generatedProof.context_id_hex || "");
        verifyCurrentBlockInput.text = String(modal.generatedProof.anchor_block_id || "");
        verifyGateAccountInput.text = gateAccountInput.text.trim();
        verifyGateProgramInput.text = gateProgramInput.text.trim();
        modal.verifyOutcome = null;
        modal.errorMessage = "";
        modal.activeTab = "verify";
        proofScroll.contentY = 0;
    }

    function runVerifyProof() {
        if (!modal.nftStore)
            return;
        var payload = verifyPayloadEdit.text.trim();
        var col = verifyCollectionInput.text.trim();
        var ctx = verifyContextInput.text.trim();
        if (!payload) {
            modal.errorMessage = "Paste a proof JSON bundle or Borsh hex string to verify.";
            return;
        }
        if (!col) {
            modal.errorMessage = "Expected Collection Definition ID is required.";
            return;
        }
        if (!ctx) {
            modal.errorMessage = "Expected Gating Context is required.";
            return;
        }

        var opts = {
            include_local_revocations: modal.checkLocalRevocations
        };
        if (verifyCurrentBlockInput.text.trim().length > 0) {
            var cb = parseInt(verifyCurrentBlockInput.text.trim(), 10);
            if (isNaN(cb) || cb < 0) {
                modal.errorMessage = "Current block must be a non-negative integer.";
                return;
            }
            opts.current_block = cb;
        }
        if (verifyGateAccountInput.text.trim().length > 0)
            opts.gate_account_id = verifyGateAccountInput.text.trim();
        if (verifyGateProgramInput.text.trim().length > 0)
            opts.gate_program_id = verifyGateProgramInput.text.trim();

        modal.errorMessage = "";
        modal.statusMessage = "Running deterministic GK-MultiTag verification...";
        modal.nftStore.verifyMembershipProof(payload, col, ctx, opts, function (res) {
            modal.statusMessage = "";
            if (res && res.ok) {
                modal.verifyOutcome = res;
            } else {
                modal.verifyOutcome = null;
                modal.errorMessage = modal.nftStore.formatError(res && res.error, "Verification call failed");
            }
        });
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        Flickable {
            id: proofScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: proofCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            onMovementStarted: {
                proofScrollAnim.stop();
                modal._scrollToBottomPending = false;
            }
            onContentHeightChanged: {
                if (modal._scrollToBottomPending && modal.visible)
                    modal._scrollToBottomNow();
            }

            TapHandler {
                onTapped: modal.forceActiveFocus()
            }

            ColumnLayout {
                id: proofCol
                width: proofScroll.width
                spacing: 12

                // SECTION 1: PROOF SPECIFICATION / VERIFICATION PAYLOAD
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: modal.activeTab === "generate" ? "PROOF SPECIFICATION" : "VERIFICATION PAYLOAD"
                            color: theme.textMuted
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.DemiBold
                        }

                        Text {
                            visible: modal.copyStatus.length > 0
                            text: modal.copyStatus
                            color: theme.statusSuccess
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.DemiBold
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        SegmentedBar {
                            TabButton {
                                text: "Generate Proof"
                                isActive: modal.activeTab === "generate"
                                onClicked: {
                                    modal.activeTab = "generate";
                                    modal.errorMessage = "";
                                }
                            }

                            TabButton {
                                text: "Verify Off-Chain"
                                isActive: modal.activeTab === "verify"
                                onClicked: {
                                    modal.activeTab = "verify";
                                    modal.errorMessage = "";
                                }
                            }
                        }
                    }

                    // TAB 1 BODY: GENERATE PROOF
                    ColumnLayout {
                        visible: modal.activeTab === "generate"
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 3
                                Layout.fillHeight: true
                                radius: 2
                                color: theme.borderActive
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Zero Trusted Setup (GK-MultiTag): Proves you hold at least one NFT in the collection for this specific gating context within a bounded block window. Hides your wallet address, holding account, balances, and exact token."
                                color: theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WordWrap
                            }
                        }

                        Flow {
                            visible: modal.nftStore && Array.isArray(modal.nftStore.collections) && modal.nftStore.collections.length > 0
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: modal.nftStore ? modal.nftStore.collections : []
                                delegate: Rectangle {
                                    readonly property bool isChosen: collectionInput.text.trim() === String(modelData.definition_id || "")
                                    implicitHeight: 26
                                    implicitWidth: colChipText.implicitWidth + 16
                                    radius: theme.radiusSmall
                                    color: isChosen ? theme.borderActive : theme.bgSurfaceSubtle

                                    Text {
                                        id: colChipText
                                        anchors.centerIn: parent
                                        text: modelData.name + " (" + modelData.owned_count + ")"
                                        color: theme.textPrimary
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeTiny
                                        font.weight: isChosen ? Font.Bold : Font.Medium
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            collectionInput.text = String(modelData.definition_id || "");
                                            programInput.text = String(modelData.nft_program_id || "");
                                        }
                                    }
                                }
                            }
                        }

                        TextField {
                            id: collectionInput
                            Layout.fillWidth: true
                            useSurfaceFill: true
                            label: "COLLECTION DEFINITION ID"
                            placeholder: "Collection definition AccountId (Base58)"
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: contextInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "GATING CONTEXT (LABEL OR 32-BYTE HEX)"
                                placeholder: "e.g. governance-vote-2026"
                            }

                            TextField {
                                id: validityInput
                                Layout.preferredWidth: 155
                                useSurfaceFill: true
                                label: "VALIDITY (BLOCKS)"
                                placeholder: "1200 (max 7200)"
                                onAccepted: modal.runGenerateProof()
                            }
                        }
                    }

                    // TAB 2 BODY: VERIFY PAYLOAD
                    ColumnLayout {
                        visible: modal.activeTab === "verify"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "PROOF PAYLOAD (JSON BUNDLE OR BORSH HEX)"
                            color: theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 96
                            radius: theme.radiusSmall
                            color: theme.bgSurface
                            border.color: verifyPayloadEdit.activeFocus ? theme.borderActive : "transparent"
                            border.width: verifyPayloadEdit.activeFocus ? 1.5 : 0
                            clip: true

                            Flickable {
                                anchors.fill: parent
                                anchors.margins: 8
                                contentWidth: width
                                contentHeight: verifyPayloadEdit.implicitHeight
                                clip: true

                                TextEdit {
                                    id: verifyPayloadEdit
                                    width: parent.width
                                    color: theme.textPrimary
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: TextEdit.WrapAnywhere
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: verifyCollectionInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "EXPECTED COLLECTION ID"
                                placeholder: "Collection Definition AccountId"
                            }

                            TextField {
                                id: verifyContextInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "EXPECTED GATING CONTEXT"
                                placeholder: "Label or 32-byte hex context"
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: theme.borderSubtle
                }

                // SECTION 2: GATE & PROGRAM OPTIONS / REVOCATION & GATE OPTIONS
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 8

                    // TAB 1 HEADER
                    RowLayout {
                        visible: modal.activeTab === "generate"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "GATE & PROGRAM OPTIONS"
                            color: theme.textMuted
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.DemiBold
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Button {
                            text: modal.showAdvanced ? "Hide" : "Configure"
                            isFlat: true
                            isCompact: true
                            onClicked: modal.showAdvanced = !modal.showAdvanced
                        }
                    }

                    Text {
                        visible: modal.activeTab === "generate" && !modal.showAdvanced
                        Layout.fillWidth: true
                        text: "Using canonical LEZ NFT program & live sequencer tip."
                        color: theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeTiny
                        wrapMode: Text.WordWrap
                    }

                    ColumnLayout {
                        visible: modal.activeTab === "generate" && modal.showAdvanced
                        Layout.fillWidth: true
                        spacing: 8

                        TextField {
                            id: programInput
                            Layout.fillWidth: true
                            useSurfaceFill: true
                            label: "NFT PROGRAM ID (OPTIONAL)"
                            placeholder: "Default canonical LEZ NFT program"
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: gateAccountInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "GATE ACCOUNT ID (OPTIONAL)"
                                placeholder: "On-chain nft-gate-verifier actor"
                            }

                            TextField {
                                id: gateProgramInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "GATE PROGRAM ID (OPTIONAL)"
                                placeholder: "Gate program AccountId"
                            }
                        }

                        TextField {
                            id: anchorBlockInput
                            Layout.fillWidth: true
                            useSurfaceFill: true
                            label: "ANCHOR BLOCK OVERRIDE (OPTIONAL / OFFLINE TEST)"
                            placeholder: "Leave empty to anchor at live sequencer tip"
                        }
                    }

                    // Derived Blinded Member Public Key Box
                    Rectangle {
                        visible: modal.activeTab === "generate" && modal.memberKeyResult !== null
                        Layout.fillWidth: true
                        implicitHeight: mkCol.implicitHeight + 16
                        radius: theme.radiusSmall
                        color: theme.bgSurface

                        ColumnLayout {
                            id: mkCol
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: "BLINDED MEMBER PUBLIC KEY • EPOCH " + (modal.memberKeyResult ? modal.memberKeyResult.current_epoch : 0)
                                    color: theme.accentCyan
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.Bold
                                }

                                Button {
                                    text: "Copy Key"
                                    isFlat: true
                                    isCompact: true
                                    onClicked: modal.copyText(modal.memberKeyResult ? modal.memberKeyResult.member_public_key_hex : "", "Member key")
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modal.memberKeyResult ? String(modal.memberKeyResult.member_public_key_hex || "") : ""
                                color: theme.textPrimary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WrapAnywhere
                            }
                        }
                    }

                    // TAB 2 HEADER
                    RowLayout {
                        visible: modal.activeTab === "verify"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "REVOCATION & GATE OPTIONS"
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
                                text: "Yes"
                                isActive: modal.checkLocalRevocations
                                onClicked: modal.checkLocalRevocations = true
                            }

                            TabButton {
                                text: "No"
                                isActive: !modal.checkLocalRevocations
                                onClicked: modal.checkLocalRevocations = false
                            }
                        }
                    }

                    ColumnLayout {
                        visible: modal.activeTab === "verify"
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: verifyCurrentBlockInput
                                Layout.preferredWidth: 150
                                useSurfaceFill: true
                                label: "CURRENT BLOCK (OPT)"
                                placeholder: "Live tip if empty"
                            }

                            TextField {
                                id: verifyGateAccountInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "GATE ACCOUNT ID (OPT)"
                                placeholder: "On-chain gate snapshot"
                            }

                            TextField {
                                id: verifyGateProgramInput
                                Layout.fillWidth: true
                                useSurfaceFill: true
                                label: "GATE PROGRAM ID (OPT)"
                                placeholder: "Gate program"
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.checkLocalRevocations ? "Local wallet epoch revocations will be checked (supersedes older proofs)." : "Local wallet epoch revocations are skipped during verification."
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                // Generated Proof Output Inspector
                Rectangle {
                    visible: modal.activeTab === "generate" && modal.generatedProof !== null
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    implicitHeight: outCol.implicitHeight + 20
                    radius: theme.radiusSmall
                    color: Qt.rgba(theme.statusSuccess.r, theme.statusSuccess.g, theme.statusSuccess.b, 0.10)
                    border.width: 1
                    border.color: theme.statusSuccess

                    ColumnLayout {
                        id: outCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: "ZK PROOF READY"
                                color: theme.statusSuccess
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                font.weight: Font.Bold
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Text {
                                text: modal.generatedProof ? (Number(modal.generatedProof.proof_size_bytes || 0) + " B  •  " + Number(modal.generatedProof.proving_time_ms || 0).toFixed(2) + " ms") : ""
                                color: theme.textSecondary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.generatedProof ? ("Epoch: #" + modal.generatedProof.epoch + "  •  Ring: " + modal.generatedProof.ring_size + " member(s)  •  Window: " + modal.generatedProof.anchor_block_id + ".." + modal.generatedProof.expires_at_block) : ""
                            color: theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.generatedProof ? ("Context Nullifier: " + modal.generatedProof.context_nullifier_hex) : ""
                            color: theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            elide: Text.ElideMiddle
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.generatedProof ? ("Epoch Tag: " + modal.generatedProof.current_epoch_tag_hex + "  •  Prior Revocations Bundled: " + ((modal.generatedProof.prior_revocation_tags_hex && modal.generatedProof.prior_revocation_tags_hex.length) ? modal.generatedProof.prior_revocation_tags_hex.length : 0)) : ""
                            color: theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            elide: Text.ElideMiddle
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Privacy verified: No wallet address, holding account ID, or token ID is included."
                            color: theme.textMuted
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            wrapMode: Text.WordWrap
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Button {
                                text: "Copy Proof JSON"
                                isFlat: true
                                isCompact: true
                                onClicked: modal.copyText(modal.generatedProof ? modal.generatedProof.bundle_json : "", "Proof JSON")
                            }

                            Button {
                                text: "Copy Borsh Hex"
                                isFlat: true
                                isCompact: true
                                onClicked: modal.copyText(modal.generatedProof ? modal.generatedProof.proof_borsh_hex : "", "Borsh proof")
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Button {
                                text: "Verify Off-Chain →"
                                isPrimary: true
                                isFlat: true
                                isCompact: true
                                onClicked: modal.sendToVerifyTab()
                            }
                        }
                    }
                }

                // Deterministic Outcome Banner
                Rectangle {
                    visible: modal.activeTab === "verify" && modal.verifyOutcome !== null
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    implicitHeight: resCol.implicitHeight + 20
                    radius: theme.radiusSmall
                    color: modal.verifyOutcome && modal.verifyOutcome.valid ? Qt.rgba(theme.statusSuccess.r, theme.statusSuccess.g, theme.statusSuccess.b, 0.12) : Qt.rgba(theme.statusDanger.r, theme.statusDanger.g, theme.statusDanger.b, 0.14)
                    border.width: 1
                    border.color: modal.verifyOutcome && modal.verifyOutcome.valid ? theme.statusSuccess : theme.statusDanger

                    ColumnLayout {
                        id: resCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: modal.verifyOutcome ? ((modal.verifyOutcome.valid ? "VALID" : "REJECTED") + "  •  " + modal.verifyOutcome.code) : ""
                            color: modal.verifyOutcome && modal.verifyOutcome.valid ? theme.statusSuccess : theme.statusDanger
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.verifyOutcome ? String(modal.verifyOutcome.message || "") : ""
                            color: theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.verifyOutcome ? ("Discloses: " + String(modal.verifyOutcome.discloses || "")) : ""
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modal.verifyOutcome ? ("Hides: " + String(modal.verifyOutcome.hides || "")) : ""
                            color: theme.textMuted
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                // Error & Status Messages
                Text {
                    visible: modal.errorMessage.length > 0
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    text: modal.errorMessage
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
                    color: theme.accentCyan
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        // Pinned Footer
        RowLayout {
            id: proofFooter
            Layout.fillWidth: true
            spacing: 10

            Button {
                visible: modal.activeTab === "generate"
                text: "Derive Member Key"
                isFlat: true
                isCompact: true
                onClicked: modal.inspectMemberKey()
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: {
                    if (modal.activeTab === "generate")
                        return (modal.nftStore && modal.nftStore.isGeneratingProof) ? "Proving..." : "Generate Proof";
                    return (modal.nftStore && modal.nftStore.isVerifyingProof) ? "Verifying..." : "Verify Proof Off-Chain";
                }
                isPrimary: true
                isFlat: true
                isCompact: true
                enabled: modal.activeTab === "generate" ? !(modal.nftStore && modal.nftStore.isGeneratingProof) : !(modal.nftStore && modal.nftStore.isVerifyingProof)
                onClicked: {
                    if (modal.activeTab === "generate")
                        modal.runGenerateProof();
                    else
                        modal.runVerifyProof();
                }
            }
        }
    }
}
