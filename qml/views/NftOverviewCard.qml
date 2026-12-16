import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Card {
    id: overviewCard

    required property var nftStore
    required property var accountStore

    signal openNftSetup
    signal openNftProof(string collectionId, string programId)

    title: "NFT Collections"
    subtitle: "Public & Shielded Non-Fungible Assets"
    implicitHeight: Math.max(295, overviewBody.implicitHeight + 88)

    headerRight: Component {
        RowLayout {
            spacing: 8

            Button {
                visible: overviewCard.nftStore && overviewCard.nftStore.pendingCredits && overviewCard.nftStore.pendingCredits.length > 0
                text: overviewCard.nftStore.isClaiming ? "Claiming..." : ("Claim " + overviewCard.nftStore.pendingCredits.length + " Pending")
                isPrimary: true
                isCompact: true
                enabled: !overviewCard.nftStore.isClaiming
                onClicked: overviewCard.nftStore.claimPendingCredits(function (res) {
                    if (res && !res.ok && overviewCard.nftStore.bridge) {
                        overviewCard.nftStore.bridge.toastRequested(res.error || "Failed to claim pending NFT credits", "error");
                    } else if (overviewCard.nftStore.bridge) {
                        overviewCard.nftStore.bridge.toastRequested("Claimed pending private NFT credit(s)", "success");
                    }
                })
            }

            SegmentedBar {
                TabButton {
                    text: "Active Account"
                    isActive: overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "active"
                    onClicked: {
                        overviewCard.nftStore.scopeFilter = "active";
                        overviewCard.nftStore.refreshCollections();
                    }
                }

                TabButton {
                    text: "All Accounts"
                    isActive: overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "all"
                    onClicked: {
                        overviewCard.nftStore.scopeFilter = "all";
                        overviewCard.nftStore.refreshCollections();
                    }
                }
            }

            Button {
                text: "Prove Ownership"
                isCompact: true
                onClicked: overviewCard.openNftProof(overviewCard.nftStore ? overviewCard.nftStore.selectedCollectionId : "", "")
            }

            Button {
                text: "+ Manage"
                isCompact: true
                onClicked: overviewCard.openNftSetup()
            }

            Button {
                iconSource: "../assets/icons/Refresh.png"
                isCompact: true
                enabled: overviewCard.nftStore && !overviewCard.nftStore.isLoading
                onClicked: overviewCard.nftStore.refreshAll()
            }
        }
    }

    ColumnLayout {
        id: overviewBody
        anchors.fill: parent
        spacing: 10

        // Compact Metrics Strip
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            InsetPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 54

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "OWNED NFTS"
                        color: theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                    }

                    Text {
                        text: String((overviewCard.nftStore && overviewCard.nftStore.nfts) ? overviewCard.nftStore.nfts.length : 0)
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSubtitle
                        font.weight: theme.weightBold
                    }
                }
            }

            InsetPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 54

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "COLLECTIONS"
                        color: theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                    }

                    Text {
                        text: String((overviewCard.nftStore && overviewCard.nftStore.collections) ? overviewCard.nftStore.collections.length : 0)
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSubtitle
                        font.weight: theme.weightBold
                    }
                }
            }

            InsetPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 54

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        text: "PENDING CREDITS"
                        color: theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                    }

                    Text {
                        readonly property int pCount: (overviewCard.nftStore && overviewCard.nftStore.pendingCredits) ? overviewCard.nftStore.pendingCredits.length : 0
                        text: String(pCount)
                        color: pCount > 0 ? theme.accentOrange : theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSubtitle
                        font.weight: theme.weightBold
                    }
                }
            }
        }

        // Error banner (non-fatal)
        Rectangle {
            visible: overviewCard.nftStore && overviewCard.nftStore.lastError.length > 0
            Layout.fillWidth: true
            implicitHeight: errText.implicitHeight + 14
            radius: theme.radiusSmall
            color: Qt.rgba(theme.statusDanger.r, theme.statusDanger.g, theme.statusDanger.b, 0.14)

            Text {
                id: errText
                anchors.fill: parent
                anchors.margins: 8
                text: overviewCard.nftStore ? overviewCard.nftStore.lastError : ""
                color: theme.statusDanger
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }
        }

        // Collection Filter Pills
        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: overviewCard.nftStore && overviewCard.nftStore.collections && overviewCard.nftStore.collections.length > 0

            Rectangle {
                height: 30
                width: allColLabel.implicitWidth + 20
                radius: theme.radiusSmall
                color: (overviewCard.nftStore.selectedCollectionId === "") ? theme.borderActive : theme.bgSurfaceElevated

                Text {
                    id: allColLabel
                    anchors.centerIn: parent
                    text: "All Collections (" + (overviewCard.nftStore.nfts ? overviewCard.nftStore.nfts.length : 0) + ")"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: overviewCard.nftStore.selectedCollectionId = ""
                }
            }

            Repeater {
                model: overviewCard.nftStore ? overviewCard.nftStore.collections : []
                delegate: Rectangle {
                    id: colPill
                    readonly property var metaInfo: overviewCard.nftStore.metadataStatusInfo(modelData.metadata_status)
                    readonly property bool isSelected: overviewCard.nftStore.selectedCollectionId === modelData.definition_id
                    height: 30
                    width: pillRow.implicitWidth + 20
                    radius: theme.radiusSmall
                    color: isSelected ? theme.borderActive : theme.bgSurfaceElevated
                    border.width: colPill.metaInfo.isHealthy ? 0 : 1
                    border.color: colPill.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange

                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: colPill.metaInfo.isHealthy ? theme.statusSuccess : (colPill.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange)
                        }

                        Text {
                            text: modelData.name + " (" + modelData.owned_count + ")"
                            color: theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: isSelected ? Font.Bold : Font.Medium
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: overviewCard.nftStore.selectedCollectionId = isSelected ? "" : modelData.definition_id
                    }
                }
            }
        }

        // Bottom Spacer
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
