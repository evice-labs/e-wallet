import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: nftItem && nftItem.collection_name ? nftItem.collection_name : "NFT Asset Detail"
    subtitle: "Inspect Collection Metadata & Send Single NFT"
    dialogWidth: 540
    dialogHeight: Math.ceil(detailCol.implicitHeight + 25 + detailFooter.implicitHeight + modal.chromeHeight)

    required property var nftStore

    property var nftItem: null
    property var resolvedMedia: null
    property var copyInfo: null
    property bool isFlipped: false
    property string errorMessage: ""
    property string statusMessage: ""

    onErrorMessageChanged: {
        if (errorMessage.length > 0)
            errorMessageTimer.restart();
        else
            errorMessageTimer.stop();
    }

    Timer {
        id: errorMessageTimer
        interval: 4000
        repeat: false
        onTriggered: modal.errorMessage = ""
    }

    readonly property var frontImagePreview: (modal.resolvedMedia && modal.resolvedMedia.image_preview) ? modal.resolvedMedia.image_preview : null
    readonly property var backImagePreview: (modal.resolvedMedia && modal.resolvedMedia.back_image_preview) ? modal.resolvedMedia.back_image_preview : null
    readonly property bool hasBackImage: !!(backImagePreview && Number(backImagePreview.width) > 0 && Number(backImagePreview.height) > 0)
    readonly property real previewAspectRatio: {
        var p = modal.frontImagePreview;
        var w = p ? Number(p.width || 0) : 0;
        var h = p ? Number(p.height || 0) : 0;
        return (w > 0 && h > 0) ? (h / w) : 1.0;
    }

    onVisibleChanged: {
        if (visible) {
            frontCanvas.repaint();
            backCanvas.repaint();
        }
    }

    onIsFlippedChanged: {
        if (visible) {
            frontCanvas.repaint();
            backCanvas.repaint();
        }
    }

    signal openNftProof(string collectionId, string programId)

    Theme {
        id: theme
    }

    function refreshMedia() {
        if (!modal.nftItem || !modal.nftStore)
            return;
        var item = modal.nftItem;
        modal.nftStore.resolveMetadataForItem(item, false, function () {
            if (modal.nftItem === item)
                modal.resolvedMedia = modal.nftStore.getResolvedMedia(item);
        });
    }

    function _syncResolvedMedia() {
        if (!modal.nftItem || !modal.nftStore)
            return;
        modal.resolvedMedia = modal.nftStore.getResolvedMedia(modal.nftItem);
        if (modal.visible) {
            frontCanvas.repaint();
            backCanvas.repaint();
        }
    }

    // The copy's own picture comes after the collection's, and Logos Storage resolves asynchronously.
    Connections {
        target: modal.nftStore
        function onCopyMediaByKeyChanged() {
            modal._syncResolvedMedia();
        }
        function onCopyInfoSettledChanged() {
            modal._syncResolvedMedia();
        }
        function onResolvedMediaByKeyChanged() {
            modal._syncResolvedMedia();
        }
    }

    function inspect(item) {
        modal.nftItem = item;
        modal.resolvedMedia = modal.nftStore ? modal.nftStore.getResolvedMedia(item) : null;
        modal.copyInfo = modal.nftStore ? modal.nftStore.getCopyInfo(item) : null;
        modal.isFlipped = false;
        modal.errorMessage = "";
        modal.statusMessage = "";
        recipientInput.text = "";
        detailScroll.contentY = 0;
        open();
        refreshMedia();
        if (modal.nftStore) {
            modal.nftStore.fetchMintedCopyInfo(item, function (info) {
                if (modal.nftItem === item)
                    modal.copyInfo = info;
            });
        }
    }

    function routeLabel() {
        if (!modal.nftItem)
            return "";
        var srcPriv = modal.nftItem.privacy === "private";
        var dest = recipientInput.text.trim();
        var lower = dest.toLowerCase();
        var dstPriv = lower.indexOf("private/") === 0 || dest.indexOf(":") !== -1 || lower.indexOf("privatekeys") === 0;
        if (srcPriv && dstPriv)
            return "Shielded ➝ Shielded (Unlinkable via send_tx)";
        if (srcPriv)
            return "Shielded ➝ Public NFT Transfer";
        if (dstPriv)
            return "Public ➝ Shielded NFT Transfer";
        return "Public ➝ Public NFT Transfer";
    }

    function submitTransfer() {
        if (!modal.nftItem || !modal.nftStore)
            return;
        var dest = recipientInput.text.trim();
        if (!dest) {
            modal.errorMessage = "Recipient address, npk:vpk keys, or .lez name is required.";
            return;
        }
        modal.errorMessage = "";
        modal.statusMessage = "Submitting NFT transfer...";
        modal.nftStore.transferNft(modal.nftItem.holding_account_id, modal.nftItem.privacy, dest, modal.nftItem.nft_program_id, modal.nftItem.definition_id, function (res) {
            if (res && res.ok) {
                modal.statusMessage = "";
                modal.close();
            } else {
                modal.statusMessage = "";
                modal.errorMessage = (res && res.error) ? String(res.error) : "NFT transfer failed";
            }
        });
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        Flickable {
            id: detailScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: detailCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: detailCol
                width: detailScroll.width
                spacing: 12

                // Metadata / Asset Identity Section
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "ASSET & METADATA"
                            color: theme.textMuted
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.DemiBold
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: modal.nftItem ? (modal.nftItem.privacy === "private" ? "SHIELDED" : "PUBLIC") : ""
                            color: (modal.nftItem && modal.nftItem.privacy === "private") ? theme.statusShielded : theme.statusPublic
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.Bold
                        }

                        Text {
                            text: {
                                if (!modal.nftItem || !modal.nftItem.holding_kind)
                                    return "";
                                return modal.nftItem.holding_kind.kind === "master" ? ("• MASTER (" + (modal.nftItem.holding_kind.print_balance || 0) + ")") : (modal.nftItem.holding_kind.owned ? "• COPY OWNED" : "• COPY EMPTY");
                            }
                            color: theme.accentCyan
                            font.family: theme.fontMono
                            font.pixelSize: theme.fontSizeTiny
                            font.weight: Font.Bold
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Collection Definition: " + (modal.nftItem ? modal.nftItem.definition_id : "-")
                        color: theme.textSecondary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                        elide: Text.ElideMiddle
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Holding Account: " + (modal.nftItem ? modal.nftItem.holding_account_id : "-")
                        color: theme.textSecondary
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeSmall
                        elide: Text.ElideMiddle
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "NFT Program: " + (modal.nftItem ? modal.nftItem.nft_program_id : "-")
                        color: theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        elide: Text.ElideMiddle
                    }

                    // Explicit Metadata Warning or Details
                    Rectangle {
                        id: metaBox
                        readonly property var metaInfo: (modal.nftStore && modal.nftItem) ? modal.nftStore.metadataStatusInfo(modal.nftItem.metadata_status, modal.resolvedMedia) : {
                            label: "",
                            severity: "ok",
                            isHealthy: true,
                            detail: ""
                        }
                        Layout.fillWidth: true
                        implicitHeight: metaBoxCol.implicitHeight + (metaBox.metaInfo.isHealthy ? 0 : 16)
                        radius: theme.radiusSmall
                        color: metaInfo.isHealthy ? "transparent" : Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.12)
                        border.width: metaInfo.isHealthy ? 0 : 1
                        border.color: metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange

                        ColumnLayout {
                            id: metaBoxCol
                            anchors.fill: parent
                            anchors.margins: metaBox.metaInfo.isHealthy ? 0 : 8
                            spacing: 6

                            Item {
                                id: flipStage
                                visible: !!(modal.frontImagePreview && Number(modal.frontImagePreview.width) > 0)
                                Layout.fillWidth: true
                                Layout.topMargin: 10
                                Layout.bottomMargin: 10
                                Layout.preferredHeight: Math.max(200, Math.min(560, Math.round((width > 0 ? width : 468) * modal.previewAspectRatio)))

                                property real flipAngle: modal.isFlipped ? 180 : 0

                                Behavior on flipAngle {
                                    NumberAnimation {
                                        duration: 420
                                        easing.type: Easing.InOutCubic
                                    }
                                }

                                transform: Rotation {
                                    origin.x: flipStage.width / 2
                                    origin.y: flipStage.height / 2
                                    axis {
                                        x: 0
                                        y: 1
                                        z: 0
                                    }
                                    angle: flipStage.flipAngle
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: theme.radiusSmall
                                    color: "transparent"
                                    clip: true

                                    RasterCanvasImage {
                                        id: frontCanvas
                                        anchors.fill: parent
                                        visible: true
                                        opacity: flipStage.flipAngle <= 90 ? 1.0 : 0.0
                                        preview: modal.frontImagePreview
                                        coverMode: false
                                    }

                                    RasterCanvasImage {
                                        id: backCanvas
                                        anchors.fill: parent
                                        visible: modal.hasBackImage
                                        opacity: (modal.hasBackImage && flipStage.flipAngle > 90) ? 1.0 : 0.0
                                        preview: modal.backImagePreview
                                        coverMode: false

                                        transform: Rotation {
                                            origin.x: backCanvas.width / 2
                                            origin.y: backCanvas.height / 2
                                            axis {
                                                x: 0
                                                y: 1
                                                z: 0
                                            }
                                            angle: 180
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: modal.hasBackImage ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (modal.hasBackImage)
                                                modal.isFlipped = !modal.isFlipped;
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: "Metadata Status: " + metaBox.metaInfo.label
                                    textFormat: Text.PlainText
                                    color: metaBox.metaInfo.isHealthy ? theme.statusSuccess : (metaBox.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange)
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    font.weight: Font.Bold
                                }

                                Item {
                                    visible: modal.hasBackImage
                                    implicitWidth: flipBtnLabel.implicitWidth
                                    implicitHeight: 24

                                    Text {
                                        id: flipBtnLabel
                                        anchors.top: parent.top
                                        text: modal.isFlipped ? "Flip to Front" : "Flip to Back"
                                        color: flipBtnMouse.containsMouse ? theme.textPrimary : theme.textSecondary
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: 2
                                        radius: 1
                                        color: flipBtnMouse.containsMouse ? theme.textPrimary : theme.borderActive
                                    }

                                    MouseArea {
                                        id: flipBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: modal.isFlipped = !modal.isFlipped
                                    }
                                }
                            }

                            // Edition number / prompt / game note from verified mint copy record
                            ColumnLayout {
                                visible: !!modal.copyInfo
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    visible: !!(modal.copyInfo && modal.copyInfo.copy_number > 0)
                                    Layout.fillWidth: true
                                    text: modal.copyInfo ? ("Edition #" + modal.copyInfo.copy_number + (modal.copyInfo.game_name ? ("  •  " + modal.copyInfo.game_name) : "")) : ""
                                    textFormat: Text.PlainText
                                    color: theme.accentCyan
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    font.weight: Font.Bold
                                }

                                Text {
                                    visible: !!(modal.copyInfo && modal.copyInfo.prompt)
                                    Layout.fillWidth: true
                                    text: (modal.copyInfo && modal.copyInfo.prompt) ? ("Prompt: " + modal.copyInfo.prompt) : ""
                                    textFormat: Text.PlainText
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeSmall
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    visible: !!(modal.copyInfo && modal.copyInfo.is_drawn_from_prompt && !modal.copyInfo.preferred_picture_uri)
                                    Layout.fillWidth: true
                                    text: "Artwork is generated dynamically by the collection app from this prompt; showing collection cover above."
                                    color: theme.textMuted
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: Text.WordWrap
                                }

                                Flow {
                                    visible: !!(modal.copyInfo && Array.isArray(modal.copyInfo.rows) && modal.copyInfo.rows.length > 0)
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Repeater {
                                        model: (modal.copyInfo && Array.isArray(modal.copyInfo.rows)) ? modal.copyInfo.rows : []
                                        delegate: Rectangle {
                                            implicitHeight: copyRowText.implicitHeight + 8
                                            implicitWidth: copyRowText.implicitWidth + 14
                                            radius: theme.radiusTiny
                                            color: theme.bgSurfaceElevated

                                            Text {
                                                id: copyRowText
                                                anchors.centerIn: parent
                                                text: String(modelData[0] || "") + ": " + String(modelData[1] || "")
                                                textFormat: Text.PlainText
                                                color: theme.textPrimary
                                                font.family: theme.fontMono
                                                font.pixelSize: theme.fontSizeTiny
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: metaBox.metaInfo.detail.length > 0
                                Layout.fillWidth: true
                                text: metaBox.metaInfo.detail
                                textFormat: Text.PlainText
                                color: theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WordWrap
                            }

                            Text {
                                visible: !!(modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.name)
                                Layout.fillWidth: true
                                text: (modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.name) ? ("Asset Name: " + modal.resolvedMedia.parsed_metadata.name) : ""
                                textFormat: Text.PlainText
                                color: theme.textPrimary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeSmall
                                font.weight: Font.DemiBold
                                wrapMode: Text.WordWrap
                            }

                            Text {
                                visible: !!(modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.description)
                                Layout.fillWidth: true
                                text: (modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.description) ? String(modal.resolvedMedia.parsed_metadata.description) : ""
                                textFormat: Text.PlainText
                                color: theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WordWrap
                            }

                            Flow {
                                visible: !!(modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.attributes && modal.resolvedMedia.parsed_metadata.attributes.length > 0)
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: (modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.attributes) ? modal.resolvedMedia.parsed_metadata.attributes : []
                                    delegate: Rectangle {
                                        implicitHeight: attrText.implicitHeight + 8
                                        implicitWidth: attrText.implicitWidth + 14
                                        radius: theme.radiusTiny
                                        color: theme.bgSurfaceElevated

                                        Text {
                                            id: attrText
                                            anchors.centerIn: parent
                                            text: String(modelData.trait_type || "") + ": " + String(modelData.value !== undefined ? modelData.value : "")
                                            textFormat: Text.PlainText
                                            color: theme.textPrimary
                                            font.family: theme.fontMono
                                            font.pixelSize: theme.fontSizeTiny
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: !!(modal.nftItem && modal.nftItem.metadata)
                                Layout.fillWidth: true
                                text: modal.nftItem && modal.nftItem.metadata ? ("Standard: " + modal.nftItem.metadata.standard + "   •   URI: " + (modal.nftItem.metadata.uri || "<empty>")) : ""
                                textFormat: Text.PlainText
                                color: theme.textPrimary
                                font.family: theme.fontMono
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WrapAnywhere
                            }

                            Text {
                                visible: !!(modal.nftItem && modal.nftItem.metadata && modal.nftItem.metadata.creators)
                                Layout.fillWidth: true
                                text: modal.nftItem && modal.nftItem.metadata ? ("Creators: " + modal.nftItem.metadata.creators) : ""
                                textFormat: Text.PlainText
                                color: theme.textSecondary
                                font.family: theme.fontFamily
                                font.pixelSize: theme.fontSizeTiny
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: theme.borderSubtle
                }

                // Send Single NFT Section
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 8

                    Text {
                        text: "TRANSFER NFT"
                        color: theme.textMuted
                        font.family: theme.fontMono
                        font.pixelSize: theme.fontSizeTiny
                        font.weight: Font.DemiBold
                    }

                    TextField {
                        id: recipientInput
                        Layout.fillWidth: true
                        useSurfaceFill: true
                        label: "RECIPIENT (ADDRESS, NPK:VPK, OR .LEZ NAME)"
                        placeholder: "Recipient holding account, Private/... or npk:vpk"
                        onAccepted: modal.submitTransfer()
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Route: " + modal.routeLabel() + "  (Recipient holding must be initialized for this collection)"
                        color: theme.textSecondary
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeTiny
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        visible: modal.errorMessage.length > 0
                        Layout.fillWidth: true
                        text: modal.errorMessage
                        color: theme.statusDanger
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        visible: modal.statusMessage.length > 0
                        Layout.fillWidth: true
                        text: modal.statusMessage
                        color: theme.accentCyan
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.borderSubtle
        }

        RowLayout {
            id: detailFooter
            Layout.fillWidth: true
            spacing: 10

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "Prove Ownership"
                isFlat: true
                isCompact: true
                visible: !!(modal.nftItem && modal.nftItem.is_owned)
                onClicked: {
                    var colId = modal.nftItem ? String(modal.nftItem.definition_id || "") : "";
                    var progId = modal.nftItem ? String(modal.nftItem.nft_program_id || "") : "";
                    modal.close();
                    modal.openNftProof(colId, progId);
                }
            }

            Button {
                text: (modal.nftStore && modal.nftStore.isSubmitting) ? "Sending..." : "Send NFT"
                isPrimary: true
                isFlat: true
                isCompact: true
                enabled: !!(modal.nftItem && modal.nftItem.is_owned && modal.nftStore && !modal.nftStore.isSubmitting)
                onClicked: modal.submitTransfer()
            }
        }
    }
}
