import QtQuick
import QtQuick.Layouts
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

    // RESPONSIVE DASHBOARD VIEW
    ColumnLayout {
        id: dashboardContainer
        anchors.fill: parent
        anchors.margins: 20
        spacing: 0
        visible: bridge.isInitialized && !bridge.isLocked && accountStore.isReady

        property string activeView: "wallet" // "wallet" | "nfts"
        readonly property int responsiveBreakpoint: 920
        readonly property bool isNarrow: width < responsiveBreakpoint
        readonly property bool isFlexible: bodyViewport.height >= 640
        readonly property real row1MinH: activeView === "wallet" ? Math.max(295, navCard.implicitHeight, balanceView.implicitHeight, transferView.implicitHeight) : Math.max(295, navCard.implicitHeight, nftOverviewCard.implicitHeight)
        readonly property real row2MinH: Math.max(430, bridgeView.implicitHeight + 12 + testimonialView.implicitHeight, ledgerView.implicitHeight)
        readonly property real computedRow1H: Math.max(row1MinH, isFlexible ? (bodyViewport.height - 12) * 0.40 : row1MinH)
        readonly property real computedRow2H: Math.max(row2MinH, isFlexible ? (bodyViewport.height - 12) * 0.60 : row2MinH)

        SeedBackupBanner {
            Layout.fillWidth: true
            Layout.bottomMargin: 10
            visible: bridge.needsSeedBackupNotice
            onOpenBackupModal: modalHost.openRevealSeed()
        }

        // SCROLLABLE BODY CONTAINER
        Item {
            id: bodyViewport
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Flickable {
                id: flickable
                anchors.fill: parent
                anchors.rightMargin: scrollTrack.visible ? 10 : 0
                contentWidth: width
                contentHeight: dashboardCol.implicitHeight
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

                TapHandler {
                    onTapped: root.forceActiveFocus()
                }

                ColumnLayout {
                    id: dashboardCol
                    width: flickable.width
                    spacing: 12

                    // ROW 1: NAVIGATION BENTO CARD + PRIMARY WORKSPACE CARDS
                    GridLayout {
                        id: row1Grid
                        Layout.fillWidth: true
                        columns: dashboardContainer.isNarrow ? 1 : (dashboardContainer.activeView === "wallet" ? 3 : 2)
                        columnSpacing: 12
                        rowSpacing: 12
                        Layout.preferredHeight: dashboardContainer.isNarrow ? -1 : dashboardContainer.computedRow1H

                        DashboardNavCard {
                            id: navCard
                            isHorizontal: dashboardContainer.isNarrow
                            Layout.fillWidth: dashboardContainer.isNarrow
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 148
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            bridge: bridge
                            accountStore: accountStore
                            nftStore: nftStore
                            activeView: dashboardContainer.activeView
                            onSelectView: viewName => {
                                dashboardContainer.activeView = viewName;
                                flickable.contentY = 0;
                                if (viewName === "nfts" && nftStore && !nftStore.isLoading)
                                    nftStore.refreshAll();
                            }
                            onOpenProfileModal: modalHost.openProfile()
                        }

                        BalanceView {
                            id: balanceView
                            visible: dashboardContainer.activeView === "wallet"
                            Layout.fillWidth: dashboardContainer.isNarrow
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : Math.max(220, Math.floor((row1Grid.width - 12) / 2) - 148 - 12)
                            bridge: bridge
                            accountStore: accountStore
                            onOpenAddTokenModal: modalHost.openAddToken()
                        }

                        TransferView {
                            id: transferView
                            visible: dashboardContainer.activeView === "wallet"
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 1
                            bridge: bridge
                            accountStore: accountStore
                            transferCtrl: transferCtrl
                            ledgerViewRef: ledgerView
                        }

                        NftOverviewCard {
                            id: nftOverviewCard
                            visible: dashboardContainer.activeView === "nfts"
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            Layout.preferredWidth: dashboardContainer.isNarrow ? -1 : 1
                            nftStore: nftStore
                            accountStore: accountStore
                            onOpenNftSetup: modalHost.openNftSetup()
                            onOpenNftProof: (colId, progId) => modalHost.openNftProof(colId, progId)
                        }
                    }

                    // ROW 2 (WALLET): ECOSYSTEM (MINING/TESTIMONIALS) & ACTIVITY LEDGER
                    GridLayout {
                        id: row2Grid
                        visible: dashboardContainer.activeView === "wallet"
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
                                onOpenInfoModal: infoData => modalHost.showInfo(infoData)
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
                                modalHost.inspectTx(txData);
                                if (txData && !ledgerView.isL1BridgeTx(txData) && !/^Block #\d+$/.test(String(txData.block || ""))) {
                                    ledgerView.reconcilePendingTransactions();
                                }
                            }
                            onTxStatusUpdated: (txHash, block, isPending, isFailed) => modalHost.updateTxStatus(txHash, block, isPending, isFailed)
                        }
                    }

                    // ROW 2 (NFTs): FULL-WIDTH NFT GALLERY
                    NftGalleryView {
                        id: nftGalleryView
                        visible: dashboardContainer.activeView === "nfts"
                        Layout.fillWidth: true
                        minPageHeight: dashboardContainer.isNarrow ? 260 : Math.max(260, bodyViewport.height - dashboardContainer.computedRow1H - 12)
                        Layout.preferredHeight: implicitHeight
                        nftStore: nftStore
                        accountStore: accountStore
                        onOpenNftDetail: nftItem => modalHost.inspectNft(nftItem)
                        onOpenNftSetup: modalHost.openNftSetup()
                    }
                }
            }

            // STATIC VIEWPORT SCROLLBAR TRACK & THUMB
            ViewportScrollBar {
                id: scrollTrack
                flickable: flickable
            }
        }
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
