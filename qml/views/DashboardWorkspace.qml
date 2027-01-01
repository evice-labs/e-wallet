import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ColumnLayout {
    id: dashboardContainer

    required property var bridge
    required property var accountStore
    required property var transferCtrl
    required property var bridgeCtrl
    required property var testimonialCtrl
    required property var nftStore
    required property var modalHost

    readonly property alias ledgerView: ledgerView
    property string activeView: "wallet" // "wallet" | "nfts"
    readonly property int responsiveBreakpoint: 880
    readonly property bool isNarrow: width < responsiveBreakpoint
    readonly property real row1H: Math.max(254, balanceView.implicitHeight, transferView.implicitHeight)
    readonly property real row2MinH: Math.max(380, bridgeView.implicitHeight + 36 + testimonialView.implicitHeight, ledgerView.implicitHeight)
    readonly property real row2H: Math.max(row2MinH, bodyViewport.height - row1H - 42)

    signal requestRootFocus

    spacing: 24

    SeedBackupBanner {
        Layout.fillWidth: true
        visible: dashboardContainer.bridge.needsSeedBackupNotice
        onOpenBackupModal: dashboardContainer.modalHost.openRevealSeed()
    }

    // PINNED TOP FRAMELESS HEADER
    DashboardHeader {
        id: dashboardHeader
        Layout.fillWidth: true
        z: 20
        bridge: dashboardContainer.bridge
        accountStore: dashboardContainer.accountStore
        nftStore: dashboardContainer.nftStore
        activeView: dashboardContainer.activeView
        onSelectView: viewName => {
            dashboardContainer.activeView = viewName;
            flickable.contentY = 0;
            if (viewName === "nfts" && dashboardContainer.nftStore && !dashboardContainer.nftStore.isLoading)
                dashboardContainer.nftStore.refreshAll();
        }
        onOpenProfileModal: dashboardContainer.modalHost.openProfile()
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
            interactive: !dashboardContainer.modalHost.hasOpenModal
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
                enabled: !dashboardContainer.modalHost.hasOpenModal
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
                    dashboardContainer.requestRootFocus();
                }
            }

            ColumnLayout {
                id: dashboardCol
                width: flickable.width
                spacing: 42

                // ROW 1 (WALLET): ANIMATED BALANCE HERO + OUTLINED TRANSFER & GLOBE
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
                        bridge: dashboardContainer.bridge
                        accountStore: dashboardContainer.accountStore
                        onOpenAddTokenModal: dashboardContainer.modalHost.openAddToken()
                        onOpenTokenHoldingsModal: dashboardContainer.modalHost.openTokenHoldings()
                    }

                    TransferView {
                        id: transferView
                        Layout.fillWidth: true
                        Layout.fillHeight: !dashboardContainer.isNarrow
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : dashboardContainer.row1H
                        bridge: dashboardContainer.bridge
                        accountStore: dashboardContainer.accountStore
                        transferCtrl: dashboardContainer.transferCtrl
                        ledgerViewRef: ledgerView
                        onOpenReceiveModal: dashboardContainer.modalHost.openReceive()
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
                            bridge: dashboardContainer.bridge
                            accountStore: dashboardContainer.accountStore
                            bridgeCtrl: dashboardContainer.bridgeCtrl
                            ledgerViewRef: ledgerView
                            onOpenInfoModal: infoData => dashboardContainer.modalHost.showInfo(infoData)
                        }

                        TestimonialsView {
                            id: testimonialView
                            Layout.fillWidth: true
                            Layout.fillHeight: !dashboardContainer.isNarrow
                            Layout.preferredHeight: dashboardContainer.isNarrow ? implicitHeight : -1
                            bridge: dashboardContainer.bridge
                            accountStore: dashboardContainer.accountStore
                            testimonialCtrl: dashboardContainer.testimonialCtrl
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
                        bridge: dashboardContainer.bridge
                        accountStore: dashboardContainer.accountStore
                        onOpenTxDetailModal: txData => {
                            dashboardContainer.modalHost.inspectTx(txData);
                            if (txData && !ledgerView.isL1BridgeTx(txData) && !/^Block #\d+$/.test(String(txData.block || ""))) {
                                ledgerView.reconcilePendingTransactions();
                            }
                        }
                        onTxStatusUpdated: (txHash, block, isPending, isFailed) => dashboardContainer.modalHost.updateTxStatus(txHash, block, isPending, isFailed)
                    }
                }

                // NFTs WORKSPACE
                NftOverviewCard {
                    id: nftOverviewCard
                    visible: dashboardContainer.activeView === "nfts"
                    Layout.fillWidth: true
                    nftStore: dashboardContainer.nftStore
                    accountStore: dashboardContainer.accountStore
                    onOpenNftSetup: tabName => dashboardContainer.modalHost.openNftSetup(tabName)
                    onOpenNftProof: (colId, progId) => dashboardContainer.modalHost.openNftProof(colId, progId)
                }

                NftGalleryView {
                    id: nftGalleryView
                    visible: dashboardContainer.activeView === "nfts"
                    Layout.fillWidth: true
                    minPageHeight: dashboardContainer.isNarrow ? 280 : Math.max(280, bodyViewport.height - nftOverviewCard.implicitHeight - 42)
                    Layout.preferredHeight: implicitHeight
                    nftStore: dashboardContainer.nftStore
                    accountStore: dashboardContainer.accountStore
                    onOpenNftDetail: nftItem => dashboardContainer.modalHost.inspectNft(nftItem)
                    onOpenNftSetup: tabName => dashboardContainer.modalHost.openNftSetup(tabName)
                }
            }
        }

        // STATIC VIEWPORT SCROLLBAR TRACK & THUMB
        ViewportScrollBar {
            id: scrollTrack
            flickable: flickable
            enabled: !dashboardContainer.modalHost.hasOpenModal
        }
    }
}
