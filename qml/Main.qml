import QtQuick
import QtQuick.Layouts
import "theme"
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
        onNftTransferSuccess: (txHash, detail, destination, routeStr) => {
            var activeId = (accountStore.activeAccount && accountStore.activeAccount.account_id) ? accountStore.activeAccount.account_id : "";
            ledgerView.addActivity(destination, "NFT", "Transfers", "1 NFT", detail, false, txHash, "275,640", "Pending", routeStr, activeId, "10,000,000", activeId, destination);
        }
        onNftInitSuccess: (txHash, accountId, definitionId) => {
            ledgerView.addActivity(definitionId, "NFT Init", "Transfers", "0", "Initialize NFT Holding (" + nftStore.shortId(definitionId) + ")", false, txHash, "275,640", "Pending", "Account ➝ NFT Definition", accountId, "10,000,000", accountId, definitionId);
        }
    }
    ApprovalManager {
        id: approvalManager
        bridge: bridge
        accountStore: accountStore
        ledgerViewRef: ledgerView
        onPromptReceived: prompt => approvalModal.open()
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
        onOpenRestoreModal: restoreWalletModal.open()
    }

    // LOCK SCREEN LIFECYCLE VIEW
    LockScreenView {
        id: lockScreenView
        anchors.fill: parent
        visible: bridge.isInitialized && (bridge.isLocked || !accountStore.isReady)
        bridge: bridge
        accountStore: accountStore
        onOpenRestoreModal: restoreWalletModal.open()
    }

    // RESPONSIVE DASHBOARD VIEW
    ColumnLayout {
        id: dashboardContainer
        anchors.fill: parent
        anchors.margins: 20
        spacing: 0
        visible: bridge.isInitialized && !bridge.isLocked && accountStore.isReady

        readonly property int responsiveBreakpoint: 880
        readonly property bool isNarrow: width < responsiveBreakpoint
        readonly property bool isFlexible: height >= 700
        readonly property real computedRow1H: isFlexible ? (height - 12) * 0.40 : 285
        readonly property real computedRow2H: isFlexible ? (height - 12) * 0.60 : 410

        SeedBackupBanner {
            Layout.fillWidth: true
            Layout.bottomMargin: 10
            visible: bridge.needsSeedBackupNotice
            onOpenBackupModal: revealSeedModal.open()
        }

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
                contentHeight: mainCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick

                Behavior on contentY {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutQuad
                    }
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
                    id: mainCol
                    width: flickable.width
                    spacing: 12

                    // SECTION 1: BALANCE & TRANSFER (Grid in Desktop / Stacked in Narrow)
                    GridLayout {
                        id: row1Grid
                        Layout.fillWidth: true
                        columns: dashboardContainer.isNarrow ? 1 : 2
                        columnSpacing: 12
                        rowSpacing: 12
                        Layout.preferredHeight: dashboardContainer.isNarrow ? -1 : dashboardContainer.computedRow1H

                        BalanceView {
                            id: balanceView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 1
                            bridge: bridge
                            accountStore: accountStore
                            onOpenCreateAccount: createAccountModal.open()
                            onOpenProfileModal: profileModal.open()
                            onOpenAddTokenModal: addTokenModal.open()
                        }

                        TransferView {
                            id: transferView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 1
                            bridge: bridge
                            accountStore: accountStore
                            transferCtrl: transferCtrl
                            ledgerViewRef: ledgerView
                        }
                    }

                    // SECTION 1B: NFT GALLERY (GROUPED BY COLLECTION)
                    NftGalleryView {
                        id: nftGalleryView
                        Layout.fillWidth: true
                        nftStore: nftStore
                        accountStore: accountStore
                        onOpenNftDetail: nftItem => nftDetailModal.inspect(nftItem)
                        onOpenNftSetup: nftSetupModal.open()
                    }

                    // SECTION 2: ECOSYSTEM (MINING/TESTIMONIALS) & ACTIVITY LEDGER
                    GridLayout {
                        id: row2Grid
                        Layout.fillWidth: true
                        columns: dashboardContainer.isNarrow ? 1 : 2
                        columnSpacing: 12
                        rowSpacing: 12
                        Layout.preferredHeight: dashboardContainer.isNarrow ? -1 : dashboardContainer.computedRow2H

                        // LEFT COLUMN: EmPoWer Mining & L1 Bridge + Testimonials
                        ColumnLayout {
                            id: ecosystemCol
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 1
                            spacing: 12

                            FundingBridgeView {
                                id: bridgeView
                                Layout.fillWidth: true
                                Layout.fillHeight: !dashboardContainer.isNarrow
                                Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                                bridge: bridge
                                accountStore: accountStore
                                bridgeCtrl: bridgeCtrl
                                ledgerViewRef: ledgerView
                                onOpenInfoModal: infoData => infoModal.showInfo(infoData)
                            }

                            TestimonialsView {
                                id: testimonialView
                                Layout.fillWidth: true
                                Layout.fillHeight: !dashboardContainer.isNarrow
                                Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                                bridge: bridge
                                accountStore: accountStore
                                testimonialCtrl: testimonialCtrl
                                ledgerViewRef: ledgerView
                            }
                        }

                        // RIGHT COLUMN: Activity Feed & Transaction History
                        ActivityLedgerView {
                            id: ledgerView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 1
                            bridge: bridge
                            accountStore: accountStore
                            onOpenTxDetailModal: txData => {
                                txDetailModal.inspect(txData);
                                if (txData && !ledgerView.isL1BridgeTx(txData) && !/^Block #\d+$/.test(String(txData.block || ""))) {
                                    ledgerView.reconcilePendingTransactions();
                                }
                            }
                            onTxStatusUpdated: (txHash, block, isPending, isFailed) => txDetailModal.updateStatus(txHash, block, isPending, isFailed)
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
                    color: theme.borderActive
                }

                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function updateScroll(y) {
                        var maxRatio = 1.0 - flickable.visibleArea.heightRatio;
                        var ratio = Math.max(0, Math.min(maxRatio, (y - scrollThumb.height / 2) / scrollTrack.height));
                        flickable.contentY = (ratio / maxRatio) * Math.max(0, flickable.contentHeight - flickable.height);
                    }
                    onPositionChanged: mouse => {
                        if (pressed)
                            updateScroll(mouse.y);
                    }
                    onPressed: mouse => updateScroll(mouse.y)
                }
            }
        }
    }

    // GLOBAL MODAL DIALOGS
    TxDetailModal {
        id: txDetailModal
        accountStore: accountStore
    }
    SettingsModal {
        id: settingsModal
        bridge: bridge
        accountStore: accountStore
        onOpenRestoreWalletModal: restoreWalletModal.open()
        onOpenIdentityModal: identityModal.open()
        onOpenRevealSeedModal: revealSeedModal.open()
    }
    RevealSeedModal {
        id: revealSeedModal
        bridge: bridge
    }
    ProfileModal {
        id: profileModal
        bridge: bridge
        accountStore: accountStore
        onOpenCreateAccount: createAccountModal.open()
        onOpenSettingsModal: settingsModal.open()
    }
    RestoreWalletModal {
        id: restoreWalletModal
        bridge: bridge
        accountStore: accountStore
    }
    CreateAccountModal {
        id: createAccountModal
        accountStore: accountStore
    }
    ApprovalModal {
        id: approvalModal
        approvalManager: approvalManager
    }
    IdentityModal {
        id: identityModal
        bridge: bridge
        accountStore: accountStore
    }
    AddTokenModal {
        id: addTokenModal
        accountStore: accountStore
    }
    InfoModal {
        id: infoModal
    }
    NftDetailModal {
        id: nftDetailModal
        nftStore: nftStore
    }
    NftSetupModal {
        id: nftSetupModal
        nftStore: nftStore
        accountStore: accountStore
    }
}
