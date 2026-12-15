import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: "Manage NFT Holdings"
    subtitle: "Initialize an account holding slot or track a custom LEZ v0.4 NFT program"
    dialogWidth: 500
    dialogHeight: setupCol ? Math.max(360, Math.round(setupCol.implicitHeight + 115)) : 410

    required property var nftStore
    required property var accountStore

    property string activeTab: "init" // "init" | "program"
    property string errorMessage: ""
    property string statusMessage: ""

    Theme {
        id: theme
    }

    onVisibleChanged: {
        if (visible) {
            modal.errorMessage = "";
            modal.statusMessage = "";
            defInput.text = "";
            programOverrideInput.text = "";
            customProgInput.text = "";
        }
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
                modal.errorMessage = (res && res.error) ? String(res.error) : "Failed to initialize holding";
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
                modal.errorMessage = (res && res.error) ? String(res.error) : "Failed to register NFT program";
            }
        });
    }

    ColumnLayout {
        id: setupCol
        width: parent.width
        spacing: 12

        SegmentedBar {
            TabButton {
                text: "Initialize Holding"
                isActive: modal.activeTab === "init"
                onClicked: {
                    modal.activeTab = "init";
                    modal.errorMessage = "";
                }
            }
            TabButton {
                text: "Track NFT Program"
                isActive: modal.activeTab === "program"
                onClicked: {
                    modal.activeTab = "program";
                    modal.errorMessage = "";
                }
            }
        }

        ColumnLayout {
            visible: modal.activeTab === "init"
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: {
                    var acc = modal.accountStore ? modal.accountStore.activeAccount : null;
                    if (!acc)
                        return "Active Account: None";
                    return "Target Account (" + (acc.is_private ? "Shielded" : "Public") + "): " + acc.account_id;
                }
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                elide: Text.ElideMiddle
            }

            TextField {
                id: defInput
                Layout.fillWidth: true
                label: "COLLECTION DEFINITION ID"
                placeholder: "Base58 NftDefinition AccountId..."
                onAccepted: modal.submitInitHolding()
            }

            TextField {
                id: programOverrideInput
                Layout.fillWidth: true
                label: "NFT PROGRAM ID (OPTIONAL)"
                placeholder: "Defaults to DCRRy1brERFcJyHeUXHi84MLrwBB2gxM53kuT9Wxmw6w"
                onAccepted: modal.submitInitHolding()
            }
        }

        ColumnLayout {
            visible: modal.activeTab === "program"
            Layout.fillWidth: true
            spacing: 8

            TextField {
                id: customProgInput
                Layout.fillWidth: true
                label: "CUSTOM LEZ v0.4 NFT PROGRAM ID"
                placeholder: "Base58 deployed programs/nft AccountId..."
                onAccepted: modal.submitRegisterProgram()
            }

            Text {
                Layout.fillWidth: true
                text: "Tracked programs: " + ((modal.nftStore && modal.nftStore.nftPrograms) ? modal.nftStore.nftPrograms.join(", ") : "-")
                color: theme.textSecondary
                font.family: theme.fontMono
                font.pixelSize: theme.fontSizeTiny
                wrapMode: Text.WrapAnywhere
            }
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

        Text {
            visible: modal.statusMessage.length > 0
            Layout.fillWidth: true
            text: modal.statusMessage
            color: theme.accentCyan
            font.family: theme.fontFamily
            font.pixelSize: theme.fontSizeSmall
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Button {
                text: "Cancel"
                isCompact: true
                onClicked: modal.close()
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: modal.activeTab === "init" ? ((modal.nftStore && modal.nftStore.isSubmitting) ? "Submitting..." : "Initialize Holding") : "Save Program"
                isPrimary: true
                enabled: !(modal.nftStore && modal.nftStore.isSubmitting)
                onClicked: {
                    if (modal.activeTab === "init")
                        modal.submitInitHolding();
                    else
                        modal.submitRegisterProgram();
                }
            }
        }
    }
}
