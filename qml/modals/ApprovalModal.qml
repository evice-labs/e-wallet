import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: modal.isProofRequest ? "Private Ownership Proof Request" : (modal.isGateAction ? "On-Chain Token-Gate Proof" : (modal.isNftTransfer ? "NFT Transfer Approval" : "dApp Permission Request"))
    dialogWidth: 520
    dialogHeight: contentCol ? Math.min(620, Math.max(400, Math.round(contentCol.implicitHeight + 109))) : 480

    required property var approvalManager

    Theme {
        id: theme
    }

    readonly property var prompt: approvalManager ? approvalManager.currentPrompt : null
    readonly property var sim: approvalManager ? approvalManager.simulatedEffect : null
    readonly property string promptCategory: {
        if (modal.sim && modal.sim.prompt_category)
            return String(modal.sim.prompt_category);
        if (modal.prompt && modal.prompt.prompt_category)
            return String(modal.prompt.prompt_category);
        var rk = modal.prompt && modal.prompt.request_kind ? String(modal.prompt.request_kind) : "";
        if (rk === "nft_membership_proof")
            return "proof_request";
        if (rk === "nft_transfer" || rk === "nft_initialize_holding")
            return "nft_transfer";
        return "transaction";
    }
    readonly property bool isProofRequest: promptCategory === "proof_request"
    readonly property bool isGateAction: promptCategory === "nft_gate_action"
    readonly property bool isNftTransfer: promptCategory === "nft_transfer"
    readonly property string transferScope: (modal.sim && modal.sim.transfer_scope) ? String(modal.sim.transfer_scope) : ((modal.prompt && modal.prompt.transfer_scope) ? String(modal.prompt.transfer_scope) : "single_asset")
    readonly property var disclosesList: (modal.sim && Array.isArray(modal.sim.discloses) && modal.sim.discloses.length > 0) ? modal.sim.discloses : ((modal.prompt && Array.isArray(modal.prompt.discloses)) ? modal.prompt.discloses : [])
    readonly property var doesNotDiscloseList: (modal.sim && Array.isArray(modal.sim.does_not_disclose) && modal.sim.does_not_disclose.length > 0) ? modal.sim.does_not_disclose : ((modal.prompt && Array.isArray(modal.prompt.does_not_disclose)) ? modal.prompt.does_not_disclose : [])
    property bool _actionHandled: false

    onClosed: {
        if (!_actionHandled && approvalManager && approvalManager.isPromptActive && modal.prompt && modal.prompt.request_id) {
            approvalManager.reject(modal.prompt.request_id);
        }
        _actionHandled = false;
    }

    Connections {
        target: modal.approvalManager
        function onPromptReceived() {
            modal._actionHandled = false;
        }
        function onPromptDismissed(reqId) {
            if (modal.visible && modal.prompt && modal.prompt.request_id === reqId) {
                modal._actionHandled = true;
                modal.close();
            }
        }
    }

    function scopeLabel() {
        if (!modal.prompt)
            return "Propose";
        var rk = modal.prompt.request_kind || "contract_call";
        if (rk === "nft_membership_proof")
            return "Proof Only (No Account Access)";
        if (rk === "nft_gate_action")
            return "Proof Only • On-Chain Gate";
        if (rk === "native_transfer")
            return "Propose • Native Transfer";
        if (rk === "token_transfer")
            return "Propose • Token Transfer";
        if (rk === "nft_transfer")
            return modal.transferScope === "collection_wide" ? "COLLECTION-WIDE NFT AUTHORITY" : "Single-Asset NFT Transfer";
        if (rk === "nft_initialize_holding")
            return "Single Holding Initialization";
        if (rk === "pub_tx")
            return "Propose • Multi-Actor Pub Tx";
        return "Propose • Contract Call";
    }

    function targetLabel() {
        if (!modal.prompt)
            return "-";
        var target = modal.prompt.program_id || modal.prompt.program || modal.prompt.to || "";
        if (!target)
            return "-";
        var clean = String(target).trim();
        if (clean.toLowerCase().startsWith("public/") || clean.toLowerCase().startsWith("private/"))
            return clean;
        return "Public/" + clean;
    }

    ColumnLayout {
        id: contentCol
        anchors.fill: parent
        spacing: 12

        // 1. CALLER IDENTITY & PROGRAM REGISTRY VERIFICATION STATUS
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    Layout.fillWidth: true
                    text: modal.prompt ? (modal.prompt.dapp_name || modal.prompt.dapp_identity || "External dApp") : "External dApp"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeBody + 2
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    text: {
                        var status = modal.approvalManager ? modal.approvalManager.verificationStatus : "Verified";
                        if (status === "Verified")
                            return "VERIFIED SOURCE";
                        if (status === "Community")
                            return "COMMUNITY ENTRY";
                        if (status === "Stale")
                            return "STALE BUILD";
                        if (status === "NotChecked")
                            return "NOT CHECKED";
                        if (status === "Unavailable")
                            return "REGISTRY UNAVAILABLE";
                        if (status === "Unverified")
                            return "UNVERIFIED SOURCE";
                        return "UNTRUSTED";
                    }
                    color: {
                        var status = modal.approvalManager ? modal.approvalManager.verificationStatus : "Verified";
                        if (status === "Verified")
                            return theme.statusSuccess;
                        if (status === "Community")
                            return theme.accentCyan;
                        if (status === "Stale" || status === "Unverified")
                            return theme.accentOrange;
                        if (status === "NotChecked")
                            return theme.textMuted;
                        return theme.statusDanger;
                    }
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Text {
                text: modal.prompt ? (modal.prompt.origin || (modal.prompt.session_id ? ("Session: " + modal.prompt.session_id) : "")) : ""
                visible: text.length > 0
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                elide: Text.ElideMiddle
                Layout.fillWidth: true
            }

            Text {
                visible: text.length > 0
                Layout.fillWidth: true
                text: {
                    var parts = [];
                    if (modal.approvalManager && modal.approvalManager.verificationSource)
                        parts.push("Registry: " + modal.approvalManager.verificationSource);
                    if (modal.approvalManager && modal.approvalManager.registryLabel)
                        parts.push("Label: " + modal.approvalManager.registryLabel);
                    if (modal.approvalManager && modal.approvalManager.registryIdlSummary)
                        parts.push("IDL: " + modal.approvalManager.registryIdlSummary);
                    return parts.join("  •  ");
                }
                color: theme.textMuted
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                elide: Text.ElideMiddle
            }
        }

        // 1b. DISTINCT PROOF-ONLY BANNER OR NFT TRANSFER SCOPE BANNER
        Rectangle {
            visible: modal.isProofRequest || modal.isGateAction
            Layout.fillWidth: true
            implicitHeight: proofScopeCol.implicitHeight + 16
            radius: theme.radiusCard
            color: Qt.rgba(0.0, 0.90, 0.46, 0.10)
            border.color: Qt.rgba(0.0, 0.90, 0.46, 0.45)
            border.width: 1

            ColumnLayout {
                id: proofScopeCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                Text {
                    text: modal.isGateAction ? "ON-CHAIN GATE — ZERO ACCOUNT DISCLOSURE TO DAPP" : "PROOF ONLY — NO ACCOUNT ACCESS GRANTED"
                    color: theme.statusSuccess
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }

                Text {
                    Layout.fillWidth: true
                    text: modal.isGateAction ? "Approving submits your zero-knowledge collection proof on-chain using an internal public fee payer. Your wallet addresses, balances, and NFTs stay hidden from this dApp." : "Approving this request generates a zero-knowledge collection proof. It does NOT let this dApp see your wallet addresses, balances, NFT list, or propose transactions."
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    wrapMode: Text.WordWrap
                }
            }
        }

        Rectangle {
            visible: modal.isNftTransfer
            Layout.fillWidth: true
            implicitHeight: nftScopeCol.implicitHeight + 16
            radius: theme.radiusCard
            color: modal.transferScope === "collection_wide" ? Qt.rgba(0.94, 0.27, 0.27, 0.14) : Qt.rgba(0.04, 0.44, 0.96, 0.12)
            border.color: modal.transferScope === "collection_wide" ? theme.statusDanger : theme.borderActive
            border.width: 1

            ColumnLayout {
                id: nftScopeCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                Text {
                    text: modal.transferScope === "collection_wide" ? "WARNING: COLLECTION-WIDE AUTHORITY REQUEST" : "SINGLE-ASSET NFT TRANSFER"
                    color: modal.transferScope === "collection_wide" ? theme.statusDanger : theme.accentCyan
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeTiny
                    font.weight: Font.Bold
                }

                Text {
                    Layout.fillWidth: true
                    text: modal.transferScope === "collection_wide" ? "This approval covers the entire collection rather than a single token." : "Applies only to the single NFT holding shown below; no other holdings are approved."
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeTiny
                    wrapMode: Text.WordWrap
                }
            }
        }

        // 2. REQUEST SUMMARY & DISCLOSURE CARD
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: actionCardCol.implicitHeight + 24
            radius: theme.radiusCard
            color: theme.bgSurface
            border.color: "transparent"
            border.width: 0

            ColumnLayout {
                id: actionCardCol
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Text {
                    text: (modal.isProofRequest || modal.isGateAction) ? "Collection & Context" : "Action"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Text {
                    Layout.fillWidth: true
                    text: modal.sim ? (modal.sim.effect || "Smart contract execution") : "Simulating execution..."
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }

                ColumnLayout {
                    visible: modal.isProofRequest || modal.isGateAction || (modal.isNftTransfer && ((modal.sim && modal.sim.collection_id) || (modal.prompt && modal.prompt.collection_id)))
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        visible: !!(modal.sim && modal.sim.collection_id) || !!(modal.prompt && modal.prompt.collection_id)
                        Layout.fillWidth: true
                        text: "Collection: " + ((modal.sim && modal.sim.collection_id) ? modal.sim.collection_id : (modal.prompt ? modal.prompt.collection_id : ""))
                        color: theme.textSecondary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        elide: Text.ElideMiddle
                    }

                    Text {
                        visible: (modal.isProofRequest || modal.isGateAction) && ((modal.sim && modal.sim.context) || (modal.prompt && modal.prompt.context))
                        Layout.fillWidth: true
                        text: "Context: " + ((modal.sim && modal.sim.context) ? modal.sim.context : (modal.prompt ? modal.prompt.context : ""))
                        color: theme.accentCyan
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: modal.isNftTransfer && ((modal.sim && modal.sim.asset_id) || (modal.prompt && modal.prompt.asset_id))
                        Layout.fillWidth: true
                        text: "Asset / Holding: " + ((modal.sim && modal.sim.asset_id) ? modal.sim.asset_id : (modal.prompt ? modal.prompt.asset_id : "")) + ((modal.sim && modal.sim.holding_kind) ? (" (" + modal.sim.holding_kind + ")") : "")
                        color: theme.textSecondary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        elide: Text.ElideMiddle
                    }
                }

                // Disclosure lists for Proof Request / NFT Transfer
                ColumnLayout {
                    visible: modal.disclosesList.length > 0
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "What this discloses:"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeTiny
                        font.weight: Font.DemiBold
                    }

                    Repeater {
                        model: modal.disclosesList
                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: "• " + modelData
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                ColumnLayout {
                    visible: modal.doesNotDiscloseList.length > 0
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "What stays private:"
                        color: theme.statusSuccess
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeTiny
                        font.weight: Font.DemiBold
                    }

                    Repeater {
                        model: modal.doesNotDiscloseList
                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: "✓ " + modelData
                            color: theme.textMuted
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeTiny
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                Text {
                    visible: !modal.isProofRequest && modal.targetLabel() !== "-"
                    text: (modal.prompt && (modal.prompt.request_kind === "native_transfer" || modal.prompt.request_kind === "nft_transfer")) ? "Recipient" : "Target Program"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Text {
                    visible: !modal.isProofRequest && modal.targetLabel() !== "-"
                    Layout.fillWidth: true
                    text: modal.targetLabel()
                    color: theme.textSecondary
                    font.family: theme.fontMono
                    font.pixelSize: theme.fontSizeSmall
                    wrapMode: Text.WrapAnywhere
                }
            }
        }

        // 3. EXECUTION TELEMETRY CARD
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: telemetryCol.implicitHeight + 24
            radius: theme.radiusCard
            color: theme.bgSurface
            border.color: "transparent"
            border.width: 0

            ColumnLayout {
                id: telemetryCol
                anchors.fill: parent
                anchors.margins: 12
                spacing: 7

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Requested Scope"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Text {
                        text: modal.scopeLabel()
                        color: (modal.isProofRequest || modal.isGateAction) ? theme.statusSuccess : (modal.transferScope === "collection_wide" ? theme.statusDanger : theme.statusPublic)
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                        font.weight: Font.DemiBold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Simulation"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Text {
                        Layout.maximumWidth: 260
                        elide: Text.ElideRight
                        text: modal.sim ? (modal.sim.state_diff || "Pending") : "Pending"
                        color: theme.accentOrange
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Estimated Fee"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Text {
                        text: modal.sim ? (modal.sim.gas_fee || "~275,640 units") : "~275,640 units"
                        color: theme.textSecondary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: (modal.isProofRequest || modal.isGateAction) ? "Only approve proof requests for dApps you trust." : "Only authorize transactions from dApps you trust."
            color: theme.textMuted
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeTiny
            wrapMode: Text.WordWrap
        }

        // ACTION BUTTONS
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 12

            Button {
                text: "Reject"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                isDestructive: true
                onClicked: {
                    modal._actionHandled = true;
                    if (modal.approvalManager) {
                        modal.approvalManager.reject(modal.prompt ? modal.prompt.request_id : null);
                    }
                    modal.close();
                }
            }

            Button {
                text: modal.isProofRequest ? "Approve & Generate Proof" : (modal.isGateAction ? "Approve & Submit Proof" : (modal.isNftTransfer ? "Approve Transfer" : "Authorize & Sign"))
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                isPrimary: true
                isFlat: true
                onClicked: {
                    modal._actionHandled = true;
                    if (modal.approvalManager) {
                        modal.approvalManager.approve(modal.prompt ? modal.prompt.request_id : null);
                    }
                    modal.close();
                }
            }
        }
    }
}
