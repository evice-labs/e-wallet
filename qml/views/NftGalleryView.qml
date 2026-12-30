import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Item {
    id: galleryCard

    required property var nftStore
    required property var accountStore

    signal openNftDetail(var nftItem)
    signal openNftSetup

    property real minPageHeight: 280
    implicitWidth: 640
    implicitHeight: Math.max(minPageHeight, bodyCol.implicitHeight)

    Theme {
        id: theme
    }

    readonly property string headerTitle: {
        if (!nftStore || !nftStore.selectedCollectionId)
            return "Holdings";
        for (var i = 0; i < (nftStore.collections ? nftStore.collections.length : 0); i++) {
            if (nftStore.collections[i].definition_id === nftStore.selectedCollectionId)
                return nftStore.collections[i].name || "Holdings";
        }
        return "Holdings";
    }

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

    ColumnLayout {
        id: bodyCol
        anchors.fill: parent
        spacing: 12

        // Section Header
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: galleryCard.headerTitle
                color: theme.textPrimary
                font.family: theme.fontFamily
                font.pixelSize: 20
                font.weight: Font.Bold
            }

            Text {
                text: "Showing " + galleryCard.visibleItems.length + " asset(s)"
                color: theme.textSecondary
                font.family: theme.fontFamily
                font.pixelSize: theme.fontSizeSmall
            }
        }

        // Outlined Card Surface
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: holdingsInnerCol.implicitHeight + 32
            radius: 12
            color: "transparent"
            border.color: theme.borderSubtle
            border.width: 1

            ColumnLayout {
                id: holdingsInnerCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                // Centered Empty State
                ColumnLayout {
                    visible: galleryCard.visibleItems.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 6

                    Item {
                        Layout.fillHeight: true
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: galleryCard.nftStore && galleryCard.nftStore.isLoading ? "Syncing NFT holdings..." : "No NFTs found in current scope"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeBody
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.maximumWidth: 520
                        Layout.alignment: Qt.AlignHCenter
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
                        isFlat: true
                        isCompact: true
                        visible: !galleryCard.nftStore || !galleryCard.nftStore.isLoading
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 10
                        onClicked: galleryCard.openNftSetup()
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }

                // NFT Holdings Grid
                GridLayout {
                    visible: galleryCard.visibleItems.length > 0
                    Layout.fillWidth: true
                    columns: galleryCard.width >= 820 ? 3 : (galleryCard.width >= 540 ? 2 : 1)
                    columnSpacing: 16
                    rowSpacing: 16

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
                            radius: 10
                            color: tileHover.containsMouse ? theme.bgSurfaceElevated : theme.bgSurface
                            border.width: 1
                            border.color: tileHover.containsMouse ? theme.borderActive : "transparent"

                            ColumnLayout {
                                id: tileCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 132
                                    radius: theme.radiusSmall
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

                // Keeps non-empty grid top-aligned inside minPageHeight
                Item {
                    visible: galleryCard.visibleItems.length > 0
                    Layout.fillHeight: true
                }
            }
        }
    }
}
