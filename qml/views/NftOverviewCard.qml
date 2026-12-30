import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Item {
    id: overviewCard

    required property var nftStore
    required property var accountStore

    signal openNftSetup
    signal openNftProof(string collectionId, string programId)

    implicitWidth: 640
    implicitHeight: overviewBody.implicitHeight

    Theme {
        id: theme
    }

    ColumnLayout {
        id: overviewBody
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 16

        // Frameless Header Row
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                spacing: 2

                Text {
                    text: "Collections"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }

                Text {
                    text: "Public & Shielded Non-Fungible Assets"
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                visible: overviewCard.nftStore && overviewCard.nftStore.pendingCredits && overviewCard.nftStore.pendingCredits.length > 0
                text: overviewCard.nftStore.isClaiming ? "Claiming..." : ("Claim " + overviewCard.nftStore.pendingCredits.length + " Pending")
                isPrimary: true
                isFlat: true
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

            // Underline Scope Switcher
            RowLayout {
                spacing: 16

                Item {
                    implicitWidth: activeScopeLbl.implicitWidth
                    implicitHeight: 24

                    Text {
                        id: activeScopeLbl
                        anchors.top: parent.top
                        text: "Active Account"
                        color: (overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "active") ? theme.textPrimary : (activeScopeMouse.containsMouse ? theme.textPrimary : theme.textMuted)
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        font.weight: (overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "active") ? Font.Bold : Font.Medium
                    }

                    Rectangle {
                        visible: overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "active"
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 2
                        radius: 1
                        color: theme.borderActive
                    }

                    MouseArea {
                        id: activeScopeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            overviewCard.nftStore.scopeFilter = "active";
                            overviewCard.nftStore.refreshCollections();
                        }
                    }
                }

                Item {
                    implicitWidth: allScopeLbl.implicitWidth
                    implicitHeight: 24

                    Text {
                        id: allScopeLbl
                        anchors.top: parent.top
                        text: "All Accounts"
                        color: (overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "all") ? theme.textPrimary : (allScopeMouse.containsMouse ? theme.textPrimary : theme.textMuted)
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        font.weight: (overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "all") ? Font.Bold : Font.Medium
                    }

                    Rectangle {
                        visible: overviewCard.nftStore && overviewCard.nftStore.scopeFilter === "all"
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 2
                        radius: 1
                        color: theme.borderActive
                    }

                    MouseArea {
                        id: allScopeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            overviewCard.nftStore.scopeFilter = "all";
                            overviewCard.nftStore.refreshCollections();
                        }
                    }
                }
            }

            Button {
                text: "Prove Ownership"
                isFlat: true
                isCompact: true
                onClicked: overviewCard.openNftProof(overviewCard.nftStore ? overviewCard.nftStore.selectedCollectionId : "", "")
            }

            Button {
                text: "+ Manage"
                isFlat: true
                isCompact: true
                onClicked: overviewCard.openNftSetup()
            }

            // Refresh Icon Button
            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                opacity: (overviewCard.nftStore && overviewCard.nftStore.isLoading) ? 0.35 : 1.0

                Image {
                    anchors.centerIn: parent
                    source: "../assets/icons/Refresh.png"
                    width: 15
                    height: 15
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    smooth: true
                    opacity: refreshNftMouse.containsMouse ? 0.45 : 1.0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 100
                        }
                    }
                }

                MouseArea {
                    id: refreshNftMouse
                    anchors.fill: parent
                    hoverEnabled: !(overviewCard.nftStore && overviewCard.nftStore.isLoading)
                    cursorShape: (overviewCard.nftStore && overviewCard.nftStore.isLoading) ? Qt.BusyCursor : Qt.PointingHandCursor
                    onClicked: {
                        if (overviewCard.nftStore && !overviewCard.nftStore.isLoading)
                            overviewCard.nftStore.refreshAll();
                    }
                }
            }
        }

        // Triple Solid Accent Metric Cards (Yellow / Orange / Charcoal Gray)
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            // Owned NFTs (Solid Vivid Yellow)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 104
                radius: 12
                color: theme.miningSurface
                border.width: 0
                border.color: "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 4

                    Text {
                        text: "OWNED NFTS"
                        color: "#0A0B0E"
                        font.family: theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    Text {
                        text: String((overviewCard.nftStore && overviewCard.nftStore.nfts) ? overviewCard.nftStore.nfts.length : 0)
                        color: "#0A0B0E"
                        font.family: theme.fontFamily
                        font.pixelSize: 28
                        font.bold: true
                    }
                }
            }

            // Collections (Solid Vivid Orange)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 104
                radius: 12
                color: theme.bridgeSurface
                border.width: 0
                border.color: "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 4

                    Text {
                        text: "COLLECTIONS"
                        color: "#0A0B0E"
                        font.family: theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    Text {
                        text: String((overviewCard.nftStore && overviewCard.nftStore.collections) ? overviewCard.nftStore.collections.length : 0)
                        color: "#0A0B0E"
                        font.family: theme.fontFamily
                        font.pixelSize: 28
                        font.bold: true
                    }
                }
            }

            // Pending Credits (Solid Charcoal Gray)
            Rectangle {
                id: pendingCard
                readonly property int pCount: (overviewCard.nftStore && overviewCard.nftStore.pendingCredits) ? overviewCard.nftStore.pendingCredits.length : 0
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 104
                radius: 12
                color: theme.bgSurface
                border.width: 0
                border.color: "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 4

                    Text {
                        text: "PENDING CREDITS"
                        color: theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    Text {
                        text: String(pendingCard.pCount)
                        color: pendingCard.pCount > 0 ? theme.accentOrange : theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: 28
                        font.bold: true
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
                color: (overviewCard.nftStore.selectedCollectionId === "") ? theme.borderActive : theme.bgSurface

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
                    color: isSelected ? theme.borderActive : theme.bgSurface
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
    }
}
