import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

Item {
    id: galleryCard

    required property var nftStore
    required property var accountStore

    signal openNftDetail(var nftItem)
    signal openNftSetup(string initialTab)

    property real minPageHeight: 280
    readonly property bool isActiveScope: !!(nftStore && nftStore.scopeFilter === "active")
    readonly property bool isBusyLoading: !!(nftStore && (nftStore.isSwitchingScope || (nftStore.isLoading && visibleItems.length === 0)))
    readonly property real targetCardHeight: Math.max(340, galleryCard.minPageHeight - headerRow.implicitHeight - 12 - 32)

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

    Component {
        id: nftTileComponent

        Rectangle {
            id: nftTile
            property var itemData: null
            readonly property var safeItem: itemData || ({})
            readonly property var mediaRes: (galleryCard.nftStore && itemData) ? galleryCard.nftStore.getResolvedMedia(itemData) : null
            readonly property var metaInfo: galleryCard.nftStore.metadataStatusInfo(safeItem.metadata_status, mediaRes)
            readonly property bool isMaster: !!(safeItem.holding_kind && safeItem.holding_kind.kind === "master")
            readonly property bool isPriv: safeItem.privacy === "private"
            readonly property bool isAwaitingCopyArt: !!(galleryCard.nftStore && itemData && galleryCard.nftStore.awaitsPerCopyPicture(itemData))
            readonly property var artworkPreview: (mediaRes && mediaRes.image_preview) ? mediaRes.image_preview : null
            readonly property real artHeight: Math.max(200, height - metaCol.implicitHeight - 28)
            readonly property real artRatio: tileCanvas.hasImage ? Math.max(0.65, Math.min(1.35, tileCanvas.naturalAspectRatio)) : 1.0
            readonly property real artWidth: Math.max(200, Math.round(artHeight * artRatio))
            readonly property real preferredCardWidth: artWidth + 20

            radius: 10
            color: tileHover.containsMouse ? theme.bgSurfaceElevated : theme.bgSurface
            border.width: 1
            border.color: tileHover.containsMouse ? theme.borderActive : "transparent"

            ColumnLayout {
                id: tileCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 200
                    radius: theme.radiusSmall
                    color: tileCanvas.hasImage ? "transparent" : theme.bgInsetTrough
                    clip: true

                    RasterCanvasImage {
                        id: tileCanvas
                        anchors.fill: parent
                        preview: nftTile.artworkPreview
                        coverMode: false
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 20
                        spacing: 6
                        visible: !tileCanvas.hasImage && nftTile.isAwaitingCopyArt

                        LoadingSpinner {
                            anchors.horizontalCenter: parent.horizontalCenter
                            size: 24
                            running: nftTile.isAwaitingCopyArt && galleryCard.visible
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "Loading artwork..."
                            color: theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            elide: Text.ElideRight
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 20
                        spacing: 4
                        visible: !tileCanvas.hasImage && !nftTile.isAwaitingCopyArt

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: (nftTile.mediaRes && nftTile.mediaRes.parsed_metadata && nftTile.mediaRes.parsed_metadata.name) ? nftTile.mediaRes.parsed_metadata.name : (nftTile.safeItem.collection_name || "NFT Holding")
                            textFormat: Text.PlainText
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

                ColumnLayout {
                    id: metaCol
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: nftTile.safeItem.collection_name || galleryCard.nftStore.shortId(nftTile.safeItem.definition_id)
                            textFormat: Text.PlainText
                            color: theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeBody
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }

                        Text {
                            text: nftTile.isMaster ? ("MASTER (" + (nftTile.safeItem.holding_kind.print_balance || 0) + ")") : "COPY"
                            color: nftTile.isMaster ? theme.accentCyan : theme.textSecondary
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.Bold
                        }

                        Text {
                            visible: !!(nftTile.mediaRes && (nftTile.mediaRes.back_image_preview || nftTile.mediaRes.back_image_local_path))
                            text: "• 2-SIDED"
                            color: theme.accentYellow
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
                            text: nftTile.safeItem.account_label ? nftTile.safeItem.account_label : galleryCard.nftStore.shortId(nftTile.safeItem.holding_account_id)
                            textFormat: Text.PlainText
                            color: theme.textSecondary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Def: " + galleryCard.nftStore.shortId(nftTile.safeItem.definition_id) + "  •  Hold: " + galleryCard.nftStore.shortId(nftTile.safeItem.holding_account_id)
                        textFormat: Text.PlainText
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
                                text: nftTile.isAwaitingCopyArt ? "Loading..." : nftTile.metaInfo.label
                                color: nftTile.isAwaitingCopyArt ? theme.textSecondary : (nftTile.metaInfo.isHealthy ? theme.statusSuccess : (nftTile.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange))
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                font.weight: Font.DemiBold
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: !!(nftTile.safeItem.metadata && nftTile.safeItem.metadata.uri && nftTile.safeItem.metadata.uri.length > 0)
                                text: nftTile.safeItem.metadata ? nftTile.safeItem.metadata.uri : ""
                                textFormat: Text.PlainText
                                color: theme.textSecondary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            MouseArea {
                id: tileHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (nftTile.itemData)
                        galleryCard.openNftDetail(nftTile.itemData);
                }
            }
        }
    }

    ColumnLayout {
        id: bodyCol
        anchors.fill: parent
        spacing: 12

        // Section Header
        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            spacing: 16

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    text: galleryCard.headerTitle
                    textFormat: Text.PlainText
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

            Item {
                Layout.fillWidth: true
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 8
                visible: galleryCard.nftStore && galleryCard.nftStore.collections && galleryCard.nftStore.collections.length > 0

                Rectangle {
                    height: 34
                    width: allColLabel.implicitWidth + 20
                    radius: theme.radiusSmall
                    color: (galleryCard.nftStore.selectedCollectionId === "") ? theme.borderActive : theme.bgSurface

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
                        height: 34
                        width: pillLabel.implicitWidth + 20
                        radius: theme.radiusSmall
                        color: isSelected ? theme.borderActive : theme.bgSurface
                        border.width: colPill.metaInfo.isHealthy ? 0 : 1
                        border.color: colPill.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange

                        Text {
                            id: pillLabel
                            anchors.centerIn: parent
                            text: modelData.name + " (" + modelData.owned_count + ")"
                            textFormat: Text.PlainText
                            color: theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: isSelected ? Font.Bold : Font.Medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: galleryCard.nftStore.selectedCollectionId = isSelected ? "" : modelData.definition_id
                        }
                    }
                }
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 6
                visible: galleryFlick.hasOverflow

                Rectangle {
                    height: 34
                    width: 34
                    radius: theme.radiusSmall
                    opacity: galleryFlick.canScrollLeft ? 1.0 : 0.35
                    color: (prevSlideMouse.containsMouse && galleryFlick.canScrollLeft) ? theme.borderActive : theme.bgSurface

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: 18
                    }

                    MouseArea {
                        id: prevSlideMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: galleryFlick.canScrollLeft ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (galleryFlick.canScrollLeft)
                                galleryFlick.slideBy(-galleryFlick.slideStep);
                        }
                    }
                }

                Rectangle {
                    height: 34
                    width: 34
                    radius: theme.radiusSmall
                    opacity: galleryFlick.canScrollRight ? 1.0 : 0.35
                    color: (nextSlideMouse.containsMouse && galleryFlick.canScrollRight) ? theme.borderActive : theme.bgSurface

                    Text {
                        anchors.centerIn: parent
                        text: "›"
                        color: theme.textPrimary
                        font.family: theme.fontFamily
                        font.pixelSize: 18
                    }

                    MouseArea {
                        id: nextSlideMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: galleryFlick.canScrollRight ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (galleryFlick.canScrollRight)
                                galleryFlick.slideBy(galleryFlick.slideStep);
                        }
                    }
                }
            }
        }

        // Outlined Card Surface
        Rectangle {
            id: holdingsCard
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
                spacing: 0

                // Centered Loading State (prevents stale 1-item flicker during scope switches)
                ColumnLayout {
                    visible: galleryCard.isBusyLoading
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    Item {
                        Layout.fillHeight: true
                    }

                    LoadingSpinner {
                        Layout.alignment: Qt.AlignHCenter
                        size: 28
                        running: galleryCard.isBusyLoading
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "Loading NFT holdings..."
                        color: theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        font.weight: Font.Medium
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }

                // Empty State
                ColumnLayout {
                    visible: !galleryCard.isBusyLoading && galleryCard.visibleItems.length === 0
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

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 10
                        spacing: 10
                        visible: !galleryCard.nftStore || !galleryCard.nftStore.isLoading

                        Button {
                            text: "Claim NFT"
                            isPrimary: true
                            isFlat: true
                            isCompact: true
                            onClicked: galleryCard.openNftSetup("claim")
                        }

                        Button {
                            text: "+ Initialize Holding"
                            isFlat: true
                            isCompact: true
                            onClicked: galleryCard.openNftSetup("init")
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }

                // Horizontal Slider (Active Account centered when fitting; All Accounts slides cleanly)
                Flickable {
                    id: galleryFlick
                    visible: !galleryCard.isBusyLoading && galleryCard.visibleItems.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: galleryCard.targetCardHeight
                    clip: true
                    contentWidth: Math.max(width, galleryRow.width)
                    contentHeight: height
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: hasOverflow

                    readonly property real maxScrollX: Math.max(0, contentWidth - width)
                    readonly property bool hasOverflow: maxScrollX > 1
                    readonly property bool canScrollLeft: contentX > 1
                    readonly property bool canScrollRight: contentX < (maxScrollX - 1)
                    readonly property real slideStep: Math.max(240, Math.round(width * 0.72))

                    function slideBy(delta) {
                        var target = Math.max(0, Math.min(maxScrollX, contentX + delta));
                        slideAnim.stop();
                        slideAnim.from = contentX;
                        slideAnim.to = target;
                        slideAnim.start();
                    }

                    onMovementStarted: slideAnim.stop()
                    onMaxScrollXChanged: {
                        if (contentX > maxScrollX)
                            contentX = maxScrollX;
                    }

                    NumberAnimation {
                        id: slideAnim
                        target: galleryFlick
                        property: "contentX"
                        duration: 220
                        easing.type: Easing.OutCubic
                    }

                    WheelHandler {
                        enabled: galleryFlick.hasOverflow
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: event => {
                            var horiz = event.angleDelta.x !== 0 ? event.angleDelta.x : event.pixelDelta.x;
                            var isShiftVert = (event.modifiers & Qt.ShiftModifier) && (event.angleDelta.y !== 0 || event.pixelDelta.y !== 0);
                            if (horiz !== 0 || isShiftVert) {
                                var delta = horiz !== 0 ? horiz : (event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y);
                                slideAnim.stop();
                                galleryFlick.contentX = Math.max(0, Math.min(galleryFlick.maxScrollX, galleryFlick.contentX - delta));
                                event.accepted = true;
                            } else {
                                event.accepted = false;
                            }
                        }
                    }

                    Connections {
                        target: galleryCard.nftStore
                        function onScopeFilterChanged() {
                            slideAnim.stop();
                            galleryFlick.contentX = 0;
                        }
                        function onSelectedCollectionIdChanged() {
                            slideAnim.stop();
                            galleryFlick.contentX = 0;
                        }
                    }

                    Row {
                        id: galleryRow
                        x: (galleryCard.isActiveScope && width < galleryFlick.width) ? Math.round((galleryFlick.width - width) / 2) : 0
                        height: galleryCard.targetCardHeight
                        spacing: 16

                        Repeater {
                            model: galleryCard.visibleItems
                            delegate: Loader {
                                id: tileLoader
                                required property var modelData
                                width: Math.min(holdingsInnerCol.width, item ? item.preferredCardWidth : 280)
                                height: galleryCard.targetCardHeight
                                sourceComponent: nftTileComponent
                                onLoaded: item.itemData = tileLoader.modelData
                                onModelDataChanged: {
                                    if (item)
                                        item.itemData = tileLoader.modelData;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
