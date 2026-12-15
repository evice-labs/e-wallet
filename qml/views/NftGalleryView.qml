import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Card {
    id: galleryCard

    required property var nftStore
    required property var accountStore

    signal openNftDetail(var nftItem)
    signal openNftSetup

    title: "NFT Collections"
    subtitle: "Public & Shielded Non-Fungible Assets"
    property real minPageHeight: 360
    implicitHeight: Math.max(minPageHeight, bodyCol.implicitHeight + 92)

    readonly property var visibleItems: {
        if (!nftStore || !Array.isArray(nftStore.nfts))
            return [];
        var selected = nftStore.selectedCollectionId || "";
        if (!selected)
            return nftStore.nfts;
        var out = [];
        for (var i = 0; i < nftStore.nfts.length; i++) {
            if (nftStore.nfts[i].definition_id === selected) {
                out.push(nftStore.nfts[i]);
            }
        }
        return out;
    }

    headerRight: Component {
        RowLayout {
            spacing: 8

            Button {
                visible: galleryCard.nftStore && galleryCard.nftStore.pendingCredits && galleryCard.nftStore.pendingCredits.length > 0
                text: galleryCard.nftStore.isClaiming ? "Claiming..." : ("Claim " + galleryCard.nftStore.pendingCredits.length + " Pending")
                isPrimary: true
                isCompact: true
                enabled: !galleryCard.nftStore.isClaiming
                onClicked: galleryCard.nftStore.claimPendingCredits(function (res) {
                    if (res && !res.ok && galleryCard.nftStore.bridge) {
                        galleryCard.nftStore.bridge.toastRequested(res.error || "Failed to claim pending NFT credits", "error");
                    } else if (galleryCard.nftStore.bridge) {
                        galleryCard.nftStore.bridge.toastRequested("Claimed pending private NFT credit(s)", "success");
                    }
                })
            }

            SegmentedBar {
                TabButton {
                    text: "Active Account"
                    isActive: galleryCard.nftStore && galleryCard.nftStore.scopeFilter === "active"
                    onClicked: {
                        galleryCard.nftStore.scopeFilter = "active";
                        galleryCard.nftStore.refreshCollections();
                    }
                }
                TabButton {
                    text: "All Accounts"
                    isActive: galleryCard.nftStore && galleryCard.nftStore.scopeFilter === "all"
                    onClicked: {
                        galleryCard.nftStore.scopeFilter = "all";
                        galleryCard.nftStore.refreshCollections();
                    }
                }
            }

            Button {
                text: "+ Manage"
                isCompact: true
                onClicked: galleryCard.openNftSetup()
            }

            Button {
                iconSource: "../assets/icons/Refresh.png"
                isCompact: true
                enabled: galleryCard.nftStore && !galleryCard.nftStore.isLoading
                onClicked: galleryCard.nftStore.refreshAll()
            }
        }
    }

    ColumnLayout {
        id: bodyCol
        width: parent.width
        spacing: 12

        // Error banner (non-fatal)
        Rectangle {
            visible: galleryCard.nftStore && galleryCard.nftStore.lastError.length > 0
            Layout.fillWidth: true
            implicitHeight: errText.implicitHeight + 14
            radius: theme.radiusSmall
            color: Qt.rgba(theme.statusDanger.r, theme.statusDanger.g, theme.statusDanger.b, 0.14)

            Text {
                id: errText
                anchors.fill: parent
                anchors.margins: 8
                text: galleryCard.nftStore ? galleryCard.nftStore.lastError : ""
                color: theme.statusDanger
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }
        }

        // Collection filter pills (always includes item counts + metadata status)
        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: galleryCard.nftStore && galleryCard.nftStore.collections && galleryCard.nftStore.collections.length > 0

            Rectangle {
                height: 32
                width: allColLabel.implicitWidth + 20
                radius: theme.radiusSmall
                color: (galleryCard.nftStore.selectedCollectionId === "") ? theme.borderActive : theme.bgSurfaceElevated

                Text {
                    id: allColLabel
                    anchors.centerIn: parent
                    text: "All Collections (" + (galleryCard.nftStore.nfts ? galleryCard.nftStore.nfts.length : 0) + ")"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: galleryCard.nftStore.selectedCollectionId = ""
                }
            }

            Repeater {
                model: galleryCard.nftStore ? galleryCard.nftStore.collections : []
                delegate: Rectangle {
                    id: colPill
                    readonly property var metaInfo: galleryCard.nftStore.metadataStatusInfo(modelData.metadata_status)
                    readonly property bool isSelected: galleryCard.nftStore.selectedCollectionId === modelData.definition_id
                    height: 32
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
                        onClicked: {
                            galleryCard.nftStore.selectedCollectionId = isSelected ? "" : modelData.definition_id;
                        }
                    }
                }
            }
        }

        // Empty State
        Rectangle {
            visible: galleryCard.visibleItems.length === 0
            Layout.fillWidth: true
            implicitHeight: 168
            radius: theme.radiusSmall
            color: theme.bgInsetTrough

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 4
                width: parent.width - 32

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: galleryCard.nftStore && galleryCard.nftStore.isLoading ? "Syncing NFT holdings..." : "No NFTs found in current scope"
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeBody
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Initialize an account holding for a collection definition or switch to All Accounts to inspect all public and shielded NFTs."
                    color: theme.textSecondary
                    font.family: theme.fontFamily
                    font.pixelSize: theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }

                Button {
                    text: "+ Initialize NFT Holding"
                    isPrimary: true
                    isCompact: true
                    visible: !galleryCard.nftStore || !galleryCard.nftStore.isLoading
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    onClicked: galleryCard.openNftSetup()
                }
            }
        }

        // NFT Holdings Grid
        GridLayout {
            visible: galleryCard.visibleItems.length > 0
            Layout.fillWidth: true
            columns: galleryCard.width >= 820 ? 3 : (galleryCard.width >= 540 ? 2 : 1)
            columnSpacing: 10
            rowSpacing: 10

            Repeater {
                model: galleryCard.visibleItems
                delegate: Rectangle {
                    id: nftTile
                    readonly property var mediaRes: galleryCard.nftStore ? galleryCard.nftStore.getResolvedMedia(modelData) : null
                    readonly property var metaInfo: galleryCard.nftStore.metadataStatusInfo(modelData.metadata_status, mediaRes)
                    readonly property bool isMaster: modelData.holding_kind && modelData.holding_kind.kind === "master"
                    readonly property bool isPriv: modelData.privacy === "private"
                    readonly property string artworkPath: (mediaRes && mediaRes.image_local_path) ? String(mediaRes.image_local_path) : ""

                    Layout.fillWidth: true
                    implicitHeight: tileCol.implicitHeight + 20
                    radius: theme.radiusSmall
                    color: tileHover.containsMouse ? theme.bgSurfaceSubtle : theme.bgSurfaceElevated
                    border.width: 1
                    border.color: tileHover.containsMouse ? theme.borderActive : theme.borderSubtle

                    ColumnLayout {
                        id: tileCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 132
                            radius: theme.radiusTiny
                            color: theme.bgInsetTrough
                            clip: true

                            Image {
                                anchors.fill: parent
                                visible: nftTile.artworkPath.length > 0 && status === Image.Ready
                                source: nftTile.artworkPath.length > 0 ? ("file://" + nftTile.artworkPath) : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: false
                            }

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 20
                                spacing: 4
                                visible: nftTile.artworkPath.length === 0

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: (nftTile.mediaRes && nftTile.mediaRes.parsed_metadata && nftTile.mediaRes.parsed_metadata.name) ? nftTile.mediaRes.parsed_metadata.name : (modelData.collection_name || "NFT Holding")
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: nftTile.metaInfo.label
                                    color: nftTile.metaInfo.isHealthy ? theme.textSecondary : (nftTile.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange)
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: modelData.collection_name || galleryCard.nftStore.shortId(modelData.definition_id)
                                color: theme.textPrimary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeBody
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: nftTile.isMaster ? ("MASTER (" + (modelData.holding_kind.print_balance || 0) + ")") : "COPY"
                                color: nftTile.isMaster ? theme.accentCyan : theme.textSecondary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                font.weight: Font.Bold
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: nftTile.isPriv ? "SHIELDED" : "PUBLIC"
                                color: nftTile.isPriv ? theme.statusShielded : theme.statusPublic
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                font.weight: Font.Bold
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.account_label ? modelData.account_label : galleryCard.nftStore.shortId(modelData.holding_account_id)
                                color: theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Def: " + galleryCard.nftStore.shortId(modelData.definition_id) + "  •  Hold: " + galleryCard.nftStore.shortId(modelData.holding_account_id)
                            color: theme.textMuted
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 22
                            radius: theme.radiusTiny
                            color: nftTile.metaInfo.isHealthy ? Qt.rgba(theme.statusSuccess.r, theme.statusSuccess.g, theme.statusSuccess.b, 0.12) : Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.14)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 6

                                Text {
                                    text: nftTile.metaInfo.label
                                    color: nftTile.metaInfo.isHealthy ? theme.statusSuccess : (nftTile.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange)
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: !!(modelData.metadata && modelData.metadata.uri && modelData.metadata.uri.length > 0)
                                    text: modelData.metadata ? modelData.metadata.uri : ""
                                    color: theme.textSecondary
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: tileHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: galleryCard.openNftDetail(modelData)
                    }
                }
            }
        }
    }
}
