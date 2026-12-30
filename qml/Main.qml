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
    Connections {
        target: bridge
        function onToastRequested(message, level) {
            toastBanner.show(message, level);
        }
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

    // RESPONSIVE FRAMELESS DASHBOARD VIEW
    ColumnLayout {
        id: dashboardContainer
        anchors.fill: parent
        anchors.leftMargin: 28
        anchors.rightMargin: 28
        anchors.topMargin: 20
        anchors.bottomMargin: 20
        spacing: 24
        visible: bridge.isInitialized && !bridge.isLocked && accountStore.isReady

        property string activeView: "wallet" // "wallet" | "nfts"
        readonly property int responsiveBreakpoint: 880
        readonly property bool isNarrow: width < responsiveBreakpoint
        readonly property real row1H: Math.max(254, balanceView.implicitHeight, transferView.implicitHeight)
        readonly property real row2MinH: Math.max(380, bridgeView.implicitHeight + 36 + testimonialView.implicitHeight, ledgerView.implicitHeight)
        readonly property real row2H: Math.max(row2MinH, bodyViewport.height - row1H - 42)

        SeedBackupBanner {
            Layout.fillWidth: true
            visible: bridge.needsSeedBackupNotice
            onOpenBackupModal: modalHost.openRevealSeed()
        }

        // PINNED TOP FRAMELESS HEADER
        DashboardHeader {
            id: dashboardHeader
            Layout.fillWidth: true
            z: 20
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

        // SCROLLABLE BODY CONTAINER
        Item {
            id: bodyViewport
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Flickable {
                id: flickable
                anchors.fill: parent
                contentWidth: width
                contentHeight: Math.max(bodyViewport.height, dashboardCol.implicitHeight)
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
                    onTapped: {
                        dashboardHeader.menuOpen = false;
                        root.forceActiveFocus();
                    }
                }

                ColumnLayout {
                    id: dashboardCol
                    width: flickable.width
                    spacing: 42

                    // ROW 1 (WALLET): ANIMATED BALANCE HERO + FRAMELESS TRANSFER & GLOBE
                    GridLayout {
                        id: row1Grid
                        visible: dashboardContainer.activeView === "wallet"
                        Layout.fillWidth: true
                        columns: dashboardContainer.isNarrow ? 1 : 2
                        columnSpacing: 36
                        rowSpacing: 36

                        BalanceView {
                            id: balanceView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : dashboardContainer.row1H
                            bridge: bridge
                            accountStore: accountStore
                            onOpenAddTokenModal: modalHost.openAddToken()
                            onOpenTokenHoldingsModal: modalHost.openTokenHoldings()
                        }

                        TransferView {
                            id: transferView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : dashboardContainer.row1H
                            bridge: bridge
                            accountStore: accountStore
                            transferCtrl: transferCtrl
                            ledgerViewRef: ledgerView
                            onOpenReceiveModal: modalHost.openReceive()
                        }
                    }

                    // ROW 2 (WALLET): MINING & BRIDGE + TESTIMONIALS (LEFT) | TRANSACTIONS (RIGHT)
                    GridLayout {
                        id: row2Grid
                        visible: dashboardContainer.activeView === "wallet"
                        Layout.fillWidth: true
                        columns: dashboardContainer.isNarrow ? 1 : 2
                        columnSpacing: 36
                        rowSpacing: 36
                        Layout.preferredHeight: dashboardContainer.isNarrow ? -1 : dashboardContainer.row2H

                        ColumnLayout {
                            id: ecosystemCol
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 1
                            spacing: 36

                            FundingBridgeView {
                                id: bridgeView
                                Layout.fillWidth: true
                                Layout.preferredHeight: implicitHeight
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

                        ActivityLedgerView {
                            id: ledgerView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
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

                    // NFTs WORKSPACE
                    NftOverviewCard {
                        id: nftOverviewCard
                        visible: dashboardContainer.activeView === "nfts"
                        Layout.fillWidth: true
                        nftStore: nftStore
                        accountStore: accountStore
                        onOpenNftSetup: modalHost.openNftSetup()
                        onOpenNftProof: (colId, progId) => modalHost.openNftProof(colId, progId)
                    }

                    NftGalleryView {
                        id: nftGalleryView
                        visible: dashboardContainer.activeView === "nfts"
                        Layout.fillWidth: true
                        minPageHeight: dashboardContainer.isNarrow ? 280 : Math.max(280, bodyViewport.height - nftOverviewCard.implicitHeight - 42)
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

    // GLOBAL FLOATING TOAST NOTIFICATIONS
    ToastBanner {
        id: toastBanner
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 28
        anchors.bottomMargin: 24
        z: 250
    }
}
