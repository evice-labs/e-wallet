import QtQuick
import "theme"
import "controls"
import "state"
import "views"
import "modals"

Rectangle {
    id: root

    width: 1024
    height: 720
    color: theme.bgCanvas

    Theme {
        id: theme
    }
    WalletBridge {
        id: bridge
    }
    LogosStorageBridge {
        id: storageBridge
    }
    AccountStore {
        id: accountStore
        bridge: bridge
    }

    TransferController {
        id: transferCtrl
        bridge: bridge
        accountStore: accountStore
    }
    FundingBridgeController {
        id: bridgeCtrl
        bridge: bridge
        accountStore: accountStore
    }
    TestimonialController {
        id: testimonialCtrl
        bridge: bridge
        accountStore: accountStore
    }
    NftStore {
        id: nftStore
        bridge: bridge
        accountStore: accountStore
        storageBridge: storageBridge
        onNftTransferSuccess: (txHash, detail, destination, routeStr) => {
            var activeId = (accountStore.activeAccount && accountStore.activeAccount.account_id) ? accountStore.activeAccount.account_id : "";
            dashboardWorkspace.ledgerView.addActivity(destination, "NFT", "Transfers", "1 NFT", detail, false, txHash, "275,640", "Pending", routeStr, activeId, "10,000,000", activeId, destination);
        }
        onNftInitSuccess: (txHash, accountId, definitionId) => {
            dashboardWorkspace.ledgerView.addActivity(definitionId, "NFT Init", "Transfers", "0", "Initialize NFT Holding (" + nftStore.shortId(definitionId) + ")", false, txHash, "275,640", "Pending", "Account ➝ NFT Definition", accountId, "10,000,000", accountId, definitionId);
        }
        onNftClaimSuccess: (txHash, collectionName, holdingAccountId, payerAccountId, definitionId) => {
            var cleanPayer = String(payerAccountId || "").replace(/^public\//i, "").replace(/^private\//i, "").trim();
            var cleanHolding = String(holdingAccountId || "").replace(/^public\//i, "").replace(/^private\//i, "").trim();
            var sameAccount = cleanPayer === cleanHolding;
            var detail = "Claim " + collectionName + " (" + nftStore.shortId(cleanHolding) + ")";
            dashboardWorkspace.ledgerView.addActivity(cleanHolding, "NFT Claim", "Transfers", sameAccount ? "+1 NFT" : "1 NFT", detail, false, txHash, "275,640", "Pending", "Mint Program ➝ Public", cleanPayer, "10,000,000", cleanPayer, cleanHolding);
            if (!sameAccount && cleanHolding.length > 0) {
                dashboardWorkspace.ledgerView.addActivity("Mint Program", "NFT Claim", "Transfers", "+1 NFT", detail, true, txHash, "0 (Paid by Payer)", "Pending", "Mint Program ➝ Public", cleanHolding, "0", "Mint Program", cleanHolding);
            }
        }
    }
    ApprovalManager {
        id: approvalManager
        bridge: bridge
        accountStore: accountStore
        ledgerViewRef: dashboardWorkspace.ledgerView
        onPromptReceived: prompt => modalHost.openApproval()
    }

    // AUTO-LOCK IDLE TIMER (15 MINUTES)
    Timer {
        id: idleTimer
        interval: 15 * 60 * 1000
        running: bridge.isInitialized && !bridge.isLocked
        onTriggered: bridge.invoke("lockWallet", [])
    }

    Component.onDestruction: {
        idleTimer.stop();
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        propagateComposedEvents: true
        onPositionChanged: mouse => {
            if (idleTimer.running)
                idleTimer.restart();
        }
        onPressed: mouse => {
            if (idleTimer.running)
                idleTimer.restart();
            root.forceActiveFocus();
            mouse.accepted = false;
        }
    }

    // ONBOARDING LIFECYCLE VIEW
    OnboardingView {
        id: onboardingView
        anchors.fill: parent
        visible: !bridge.isInitialized
        bridge: bridge
        accountStore: accountStore
        onOpenRestoreModal: modalHost.openRestoreWallet()
    }

    // LOCK SCREEN LIFECYCLE VIEW
    LockScreenView {
        id: lockScreenView
        anchors.fill: parent
        visible: bridge.isInitialized && (bridge.isLocked || !accountStore.isReady)
        bridge: bridge
        accountStore: accountStore
        onOpenRestoreModal: modalHost.openRestoreWallet()
    }

    // RESPONSIVE DASHBOARD WORKSPACE
    DashboardWorkspace {
        id: dashboardWorkspace
        anchors.fill: parent
        anchors.leftMargin: 28
        anchors.rightMargin: 28
        anchors.topMargin: 20
        anchors.bottomMargin: 20
        visible: bridge.isInitialized && !bridge.isLocked && accountStore.isReady
        bridge: bridge
        accountStore: accountStore
        transferCtrl: transferCtrl
        bridgeCtrl: bridgeCtrl
        testimonialCtrl: testimonialCtrl
        nftStore: nftStore
        modalHost: modalHost
        onRequestRootFocus: root.forceActiveFocus()
    }

    // GLOBAL MODAL DIALOGS
    ModalHost {
        id: modalHost
        bridge: bridge
        accountStore: accountStore
        approvalManager: approvalManager
        nftStore: nftStore
    }
}
