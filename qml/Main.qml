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
        onNftTransferSuccess: (txHash, detail, destination, routeStr, fromAccount, definitionId) => {
            var cleanSender = nftStore.cleanAccountId(fromAccount || ((accountStore.activeAccount && accountStore.activeAccount.account_id) ? accountStore.activeAccount.account_id : ""));
            var cleanDest = nftStore.cleanAccountId(destination);
            var destAccount = null;
            if (accountStore && Array.isArray(accountStore.accounts)) {
                for (var a = 0; a < accountStore.accounts.length; a++) {
                    var rAcc = accountStore.accounts[a];
                    if (!rAcc || !rAcc.account_id)
                        continue;
                    var rId = String(rAcc.account_id).trim();
                    if (rId === cleanSender)
                        continue;
                    var matchPub = rId === cleanDest || (rAcc.public_key && String(rAcc.public_key).toLowerCase() === cleanDest.toLowerCase());
                    var matchPriv = rAcc.private_receive_keys && String(rAcc.private_receive_keys).toLowerCase() === cleanDest.toLowerCase();
                    if (matchPub || matchPriv) {
                        destAccount = rAcc;
                        break;
                    }
                }
            }
            var resolvedRoute = routeStr;
            if (destAccount && routeStr.indexOf("NFT Recipient") !== -1)
                resolvedRoute = routeStr.replace("NFT Recipient", destAccount.is_private ? "Private" : "Public");
            dashboardWorkspace.ledgerView.addActivity(destination, "NFT", "Transfers", "1 NFT", detail, false, txHash, "275,640", "Pending", resolvedRoute, cleanSender, "10,000,000", cleanSender, destAccount ? destAccount.account_id : destination);
            if (destAccount) {
                dashboardWorkspace.ledgerView.addActivity(cleanSender, "NFT", "Transfers", "+1 NFT", "Receive (" + nftStore.shortId(definitionId) + ")", true, txHash, "0 (Paid by Sender)", "Pending", resolvedRoute, destAccount.account_id, "0", cleanSender, destAccount.account_id);
            }
        }
        onNftReceiveSuccess: (txHash, detail, sender, routeStr, recipientAccountId) => {
            var cleanRec = nftStore.cleanAccountId(recipientAccountId);
            dashboardWorkspace.ledgerView.addActivity(sender, "NFT", "Transfers", "+1 NFT", detail, true, txHash, "0 (Paid by Sender)", "Pending", routeStr, cleanRec, "0", sender, cleanRec);
        }
        onNftInitSuccess: (txHash, accountId, definitionId) => {
            dashboardWorkspace.ledgerView.addActivity(definitionId, "NFT Init", "Transfers", "0", "Initialize NFT Holding (" + nftStore.shortId(definitionId) + ")", false, txHash, "275,640", "Pending", "Account ➝ NFT Definition", accountId, "10,000,000", accountId, definitionId);
        }
        onNftClaimSuccess: (txHash, collectionName, holdingAccountId, payerAccountId, definitionId) => {
            var cleanPayer = nftStore.cleanAccountId(payerAccountId);
            var cleanHolding = nftStore.cleanAccountId(holdingAccountId);
            var sameAccount = cleanPayer === cleanHolding;
            var claimDetail = "Claim " + collectionName + " (" + nftStore.shortId(cleanHolding) + ")";
            dashboardWorkspace.ledgerView.addActivity(cleanHolding, "NFT", "Transfers", sameAccount ? "+1 NFT" : "1 NFT", claimDetail, false, txHash, "275,640", "Pending", "Mint Program ➝ Public", cleanPayer, "10,000,000", cleanPayer, cleanHolding);
            if (!sameAccount && cleanHolding.length > 0) {
                var recvDetail = "Receive " + collectionName + " (" + nftStore.shortId(cleanHolding) + ")";
                dashboardWorkspace.ledgerView.addActivity("Mint Program", "NFT", "Transfers", "+1 NFT", recvDetail, true, txHash, "0 (Paid by Payer)", "Pending", "Mint Program ➝ Public", cleanHolding, "0", "Mint Program", cleanHolding);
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
