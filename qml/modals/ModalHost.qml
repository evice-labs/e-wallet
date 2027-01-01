import QtQuick
import "../controls"

Item {
    id: modalHost

    anchors.fill: parent
    z: 200

    required property var bridge
    required property var accountStore
    required property var approvalManager
    required property var nftStore

    readonly property bool hasOpenModal: txDetailModal.visible || settingsModal.visible || revealSeedModal.visible || profileModal.visible || restoreWalletModal.visible || createAccountModal.visible || approvalModal.visible || identityModal.visible || addTokenModal.visible || tokenHoldingsModal.visible || infoModal.visible || nftDetailModal.visible || nftSetupModal.visible || nftProofModal.visible || receiveModal.visible

    function openRestoreWallet() {
        restoreWalletModal.open();
    }

    function openCreateAccount() {
        createAccountModal.open();
    }

    function openProfile() {
        profileModal.open();
    }

    function openReceive() {
        receiveModal.open();
    }

    function openAddToken() {
        addTokenModal.open();
    }

    function openTokenHoldings() {
        tokenHoldingsModal.open();
    }

    function openRevealSeed() {
        revealSeedModal.open();
    }

    function openApproval() {
        approvalModal.open();
    }

    function openNftSetup(initialTab) {
        nftSetupModal.openOnTab(initialTab || "init");
    }

    function openNftProof(collectionId, programId) {
        nftProofModal.openForCollection(collectionId, programId);
    }

    function inspectNft(nftItem) {
        nftDetailModal.inspect(nftItem);
    }

    function showInfo(infoData) {
        infoModal.showInfo(infoData);
    }

    function inspectTx(txData) {
        txDetailModal.inspect(txData);
    }

    function updateTxStatus(txHash, block, isPending, isFailed) {
        txDetailModal.updateStatus(txHash, block, isPending, isFailed);
    }

    TxDetailModal {
        id: txDetailModal
        accountStore: modalHost.accountStore
    }

    SettingsModal {
        id: settingsModal
        bridge: modalHost.bridge
        accountStore: modalHost.accountStore
        nftStore: modalHost.nftStore
        onOpenRestoreWalletModal: restoreWalletModal.open()
        onOpenIdentityModal: identityModal.open()
        onOpenRevealSeedModal: revealSeedModal.open()
    }

    RevealSeedModal {
        id: revealSeedModal
        bridge: modalHost.bridge
    }

    ProfileModal {
        id: profileModal
        bridge: modalHost.bridge
        accountStore: modalHost.accountStore
        onOpenCreateAccount: createAccountModal.open()
        onOpenSettingsModal: settingsModal.open()
    }

    RestoreWalletModal {
        id: restoreWalletModal
        bridge: modalHost.bridge
        accountStore: modalHost.accountStore
    }

    CreateAccountModal {
        id: createAccountModal
        accountStore: modalHost.accountStore
    }

    ApprovalModal {
        id: approvalModal
        approvalManager: modalHost.approvalManager
    }

    IdentityModal {
        id: identityModal
        bridge: modalHost.bridge
        accountStore: modalHost.accountStore
    }

    AddTokenModal {
        id: addTokenModal
        accountStore: modalHost.accountStore
    }

    TokenHoldingsModal {
        id: tokenHoldingsModal
        accountStore: modalHost.accountStore
        onOpenAddTokenModal: addTokenModal.open()
    }

    InfoModal {
        id: infoModal
    }

    NftDetailModal {
        id: nftDetailModal
        nftStore: modalHost.nftStore
        onOpenNftProof: (colId, progId) => nftProofModal.openForCollection(colId, progId)
    }

    NftSetupModal {
        id: nftSetupModal
        nftStore: modalHost.nftStore
        accountStore: modalHost.accountStore
    }

    NftProofModal {
        id: nftProofModal
        nftStore: modalHost.nftStore
    }

    ReceiveModal {
        id: receiveModal
        accountStore: modalHost.accountStore
    }

    ToastBanner {
        id: toastBanner
        bridge: modalHost.bridge
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 28
        anchors.bottomMargin: 0
        z: 250
    }
}
