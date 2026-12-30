import QtQuick
import QtQuick.Layouts
import "../theme"
import "../controls"

ModalOverlay {
    id: modal

    title: nftItem && nftItem.collection_name ? nftItem.collection_name : "NFT Asset Detail"
    subtitle: "Inspect Collection Metadata & Send Single NFT"
    dialogWidth: 540
    dialogHeight: Math.ceil(detailCol.implicitHeight + 16 + detailFooter.implicitHeight + modal.chromeHeight)

    required property var nftStore

    property var nftItem: null
    property var resolvedMedia: null
    property string errorMessage: ""
    property string statusMessage: ""

    signal openNftProof(string collectionId, string programId)

    Theme {
        id: theme
    }

    function refreshMedia(forceRefresh) {
        if (!modal.nftItem || !modal.nftStore)
            return;
        modal.nftStore.resolveMetadataForItem(modal.nftItem, !!forceRefresh, function (res) {
            modal.resolvedMedia = res;
        });
    }

    function inspect(item) {
        modal.nftItem = item;
        modal.resolvedMedia = modal.nftStore ? modal.nftStore.getResolvedMedia(item) : null;
        modal.errorMessage = "";
        modal.statusMessage = "";
        recipientInput.text = "";
        detailScroll.contentY = 0;
        open();
        refreshMedia(false);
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
        spacing: 16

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

                // Metadata / Asset Identity Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: infoCol.implicitHeight + 24
                    radius: theme.radiusSmall
                    color: theme.bgSurface
                    border.color: "transparent"
                    border.width: 0

                    ColumnLayout {
                        id: infoCol
                        anchors.fill: parent
                        anchors.margins: 12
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
                            implicitHeight: metaBoxCol.implicitHeight + 16
                            radius: theme.radiusSmall
                            color: metaInfo.isHealthy ? theme.bgInsetTrough : Qt.rgba(theme.accentOrange.r, theme.accentOrange.g, theme.accentOrange.b, 0.12)
                            border.width: metaInfo.isHealthy ? 0 : 1
                            border.color: metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange

                            ColumnLayout {
                                id: metaBoxCol
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6

                                Rectangle {
                                    visible: !!(modal.resolvedMedia && modal.resolvedMedia.image_local_path)
                                    Layout.fillWidth: true
                                    implicitHeight: 160
                                    radius: theme.radiusTiny
                                    color: theme.bgSurface
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        source: (modal.resolvedMedia && modal.resolvedMedia.image_local_path) ? ("file://" + modal.resolvedMedia.image_local_path) : ""
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: false
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Metadata Status: " + metaBox.metaInfo.label
                                        color: metaBox.metaInfo.isHealthy ? theme.statusSuccess : (metaBox.metaInfo.severity === "danger" ? theme.statusDanger : theme.accentOrange)
                                        font.family: theme.fontFamily
                                        font.pixelSize: theme.fontSizeSmall
                                        font.weight: Font.Bold
                                    }

                                    Button {
                                        text: "Refresh Media"
                                        isFlat: true
                                        isCompact: true
                                        visible: !!(modal.nftItem && modal.nftItem.metadata && modal.nftItem.metadata.uri)
                                        onClicked: modal.refreshMedia(true)
                                    }
                                }

                                Text {
                                    visible: metaBox.metaInfo.detail.length > 0
                                    Layout.fillWidth: true
                                    text: metaBox.metaInfo.detail
                                    color: theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    visible: !!(modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.name)
                                    Layout.fillWidth: true
                                    text: (modal.resolvedMedia && modal.resolvedMedia.parsed_metadata && modal.resolvedMedia.parsed_metadata.name) ? ("Asset Name: " + modal.resolvedMedia.parsed_metadata.name) : ""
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
                                    color: theme.textPrimary
                                    font.family: theme.fontMono
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: Text.WrapAnywhere
                                }

                                Text {
                                    visible: !!(modal.nftItem && modal.nftItem.metadata && modal.nftItem.metadata.creators)
                                    Layout.fillWidth: true
                                    text: modal.nftItem && modal.nftItem.metadata ? ("Creators: " + modal.nftItem.metadata.creators) : ""
                                    color: theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeTiny
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                }

                // Send Single NFT Section
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: sendCol.implicitHeight + 24
                    radius: theme.radiusSmall
                    color: theme.bgSurface
                    border.color: "transparent"
                    border.width: 0

                    ColumnLayout {
                        id: sendCol
                        anchors.fill: parent
                        anchors.margins: 12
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
                customHeight: 34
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
                customHeight: 34
                enabled: !!(modal.nftItem && modal.nftItem.is_owned && modal.nftStore && !modal.nftStore.isSubmitting)
                onClicked: modal.submitTransfer()
            }
        }
    }
}
