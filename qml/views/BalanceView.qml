import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: balanceCard

    required property var bridge
    required property var accountStore

    signal openAddTokenModal
    signal openTokenHoldingsModal
    property string activeAssetTab: "native" // "native" | "tokens"
    property bool assetMenuOpen: false
    property real animPhase: 0.0

    readonly property bool isAnimating: balanceCard.visible && Qt.application.state === Qt.ApplicationActive

    implicitWidth: 420
    implicitHeight: balanceSectionCol.implicitHeight

    Theme {
        id: theme
    }

    onAnimPhaseChanged: bgCanvas.requestPaint()
    Component.onCompleted: bgCanvas.requestPaint()

    NumberAnimation on animPhase {
        from: 0.0
        to: Math.PI * 2.0
        duration: 14000
        loops: Animation.Infinite
        running: balanceCard.isAnimating
    }

    ColumnLayout {
        id: balanceSectionCol
        anchors.fill: parent
        spacing: 12

        // External Section Title (matches Transfer, Mining & Bridge, Testimonials, Transactions)
        Text {
            text: "Balance"
            color: theme.textPrimary
            font.family: theme.fontFamily
            font.pixelSize: 20
            font.weight: Font.Bold
        }

        // Animated Hero Surface
        Rectangle {
            id: heroSurface
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: 216
            radius: 12
            clip: true
            color: "transparent"
            border.color: "transparent"
            border.width: 0

            onWidthChanged: bgCanvas.requestPaint()
            onHeightChanged: bgCanvas.requestPaint()

            // Feathered procedural radial gradients (zero sharp edges, zero banding, pauses when inactive)
            Canvas {
                id: bgCanvas
                anchors.fill: parent
                renderTarget: Canvas.Image

                onPaint: {
                    var ctx = getContext("2d");
                    var w = bgCanvas.width;
                    var h = bgCanvas.height;
                    if (w <= 0 || h <= 0)
                        return;

                    ctx.clearRect(0, 0, w, h);
                    ctx.save();
                    var r = Math.min(heroSurface.radius, w * 0.5, h * 0.5);
                    ctx.beginPath();
                    ctx.moveTo(r, 0);
                    ctx.arcTo(w, 0, w, h, r);
                    ctx.arcTo(w, h, 0, h, r);
                    ctx.arcTo(0, h, 0, 0, r);
                    ctx.arcTo(0, 0, w, 0, r);
                    ctx.closePath();
                    ctx.clip();

                    // Smooth diagonal deep-sapphire base
                    var base = ctx.createLinearGradient(0, 0, w, h);
                    base.addColorStop(0.0, "#071429");
                    base.addColorStop(0.55, "#0E2D5C");
                    base.addColorStop(1.0, "#091830");
                    ctx.fillStyle = base;
                    ctx.fillRect(0, 0, w, h);

                    var p = balanceCard.animPhase;

                    // Soft radial glow 1 (upper-right sapphire drift)
                    var x1 = w * (0.68 + 0.16 * Math.sin(p));
                    var y1 = h * (0.28 + 0.14 * Math.cos(p));
                    var r1 = Math.max(w, h) * 0.72;
                    var g1 = ctx.createRadialGradient(x1, y1, 0, x1, y1, r1);
                    g1.addColorStop(0.0, "rgba(30, 111, 255, 0.34)");
                    g1.addColorStop(0.45, "rgba(18, 74, 178, 0.16)");
                    g1.addColorStop(1.0, "rgba(10, 32, 72, 0.0)");
                    ctx.fillStyle = g1;
                    ctx.fillRect(0, 0, w, h);

                    // Soft radial glow 2 (lower-left subtle cyan drift)
                    var x2 = w * (0.26 + 0.14 * Math.cos(p + 1.2));
                    var y2 = h * (0.78 + 0.12 * Math.sin(p + 1.2));
                    var r2 = Math.max(w, h) * 0.62;
                    var g2 = ctx.createRadialGradient(x2, y2, 0, x2, y2, r2);
                    g2.addColorStop(0.0, "rgba(56, 189, 248, 0.16)");
                    g2.addColorStop(0.5, "rgba(24, 98, 176, 0.07)");
                    g2.addColorStop(1.0, "rgba(8, 22, 48, 0.0)");
                    ctx.fillStyle = g2;
                    ctx.fillRect(0, 0, w, h);
                    ctx.restore();
                }
            }

            // Outside click target to close inline asset menu
            MouseArea {
                visible: balanceCard.assetMenuOpen
                anchors.fill: parent
                z: 5
                onClicked: balanceCard.assetMenuOpen = false
            }

            ColumnLayout {
                id: balanceBody
                anchors.fill: parent
                anchors.margins: 20
                spacing: 6
                z: 10

                // Asset View Selector Trigger ("Total LGO Balance (units) ▾")
                Item {
                    Layout.fillWidth: true
                    implicitHeight: assetTriggerRow.implicitHeight + 4
                    z: 20

                    RowLayout {
                        id: assetTriggerRow
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            text: balanceCard.activeAssetTab === "native" ? "Total LGO Balance (units)" : "Fungible Token Holdings"
                            color: Qt.rgba(1.0, 1.0, 1.0, 0.78)
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall + 1
                            font.weight: Font.Medium
                        }

                        Image {
                            source: "../assets/icons/Dropdown.png"
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            smooth: true
                            opacity: assetTriggerMouse.containsMouse ? 1.0 : 0.78
                            rotation: balanceCard.assetMenuOpen ? 180 : 0

                            Behavior on rotation {
                                NumberAnimation {
                                    duration: 150
                                    easing.type: Easing.OutQuad
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: assetTriggerMouse
                        width: assetTriggerRow.implicitWidth + 12
                        height: parent.height + 6
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: balanceCard.assetMenuOpen = !balanceCard.assetMenuOpen
                    }

                    // Inline Asset Switcher Dropdown
                    Rectangle {
                        visible: balanceCard.assetMenuOpen
                        anchors.top: parent.bottom
                        anchors.topMargin: 6
                        anchors.left: parent.left
                        width: 196
                        height: assetMenuCol.implicitHeight + 12
                        radius: theme.radiusLarge
                        color: theme.bgSurface
                        border.color: "transparent"
                        border.width: 0
                        z: 30

                        ColumnLayout {
                            id: assetMenuCol
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 2

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                radius: theme.radiusMedium
                                color: nativeOptMouse.containsMouse ? theme.bgSurfaceElevated : (balanceCard.activeAssetTab === "native" ? Qt.rgba(1.0, 1.0, 1.0, 0.06) : "transparent")

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "LEZ Native"
                                    color: balanceCard.activeAssetTab === "native" ? theme.textPrimary : theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeBody
                                    font.weight: balanceCard.activeAssetTab === "native" ? Font.Bold : Font.Medium
                                }

                                MouseArea {
                                    id: nativeOptMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        balanceCard.activeAssetTab = "native";
                                        balanceCard.assetMenuOpen = false;
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                radius: theme.radiusMedium
                                color: tokenOptMouse.containsMouse ? theme.bgSurfaceElevated : (balanceCard.activeAssetTab === "tokens" ? Qt.rgba(1.0, 1.0, 1.0, 0.06) : "transparent")

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Token Program"
                                    color: balanceCard.activeAssetTab === "tokens" ? theme.textPrimary : theme.textSecondary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeBody
                                    font.weight: balanceCard.activeAssetTab === "tokens" ? Font.Bold : Font.Medium
                                }

                                MouseArea {
                                    id: tokenOptMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        balanceCard.activeAssetTab = "tokens";
                                        balanceCard.assetMenuOpen = false;
                                        accountStore.refreshTokens();
                                    }
                                }
                            }
                        }
                    }
                }

                // Hero Balance Readout
                Text {
                    visible: balanceCard.activeAssetTab === "native" || !accountStore.tokens || accountStore.tokens.length === 0
                    text: {
                        if (balanceCard.activeAssetTab === "native") {
                            return accountStore.activeTotalBalance;
                        }
                        return "0 Registered Tokens";
                    }
                    color: theme.textPrimary
                    font.family: theme.fontFamily
                    font.pixelSize: {
                        if (balanceCard.activeAssetTab === "native") {
                            return balanceCard.width < 400 ? 36 : 52;
                        }
                        return balanceCard.width < 400 ? 28 : 34;
                    }
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                // Token Program Holdings Preview
                ColumnLayout {
                    visible: balanceCard.activeAssetTab === "tokens"
                    Layout.fillWidth: true
                    spacing: 0

                    Repeater {
                        model: (accountStore.tokens || []).slice(0, 3)
                        delegate: Item {
                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: 40

                            RowLayout {
                                anchors.fill: parent
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Row {
                                        spacing: 7

                                        Text {
                                            text: modelData.symbol
                                            color: theme.textPrimary
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeSmall
                                            font.weight: Font.Bold
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.is_shielded ? "SHIELDED" : "PUBLIC"
                                            color: modelData.is_shielded ? theme.statusShielded : theme.statusPublic
                                            font.family: theme.fontFamily
                                            font.pixelSize: theme.fontSizeTiny
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name + " • " + (modelData.holding_id || "Holding")
                                        color: Qt.rgba(1.0, 1.0, 1.0, 0.55)
                                        font.family: theme.fontMono
                                        font.pixelSize: theme.fontSizeTiny
                                        elide: Text.ElideMiddle
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                    text: (modelData.formatted_balance || "0") + " " + modelData.symbol
                                    color: theme.textPrimary
                                    font.family: theme.fontFamily
                                    font.pixelSize: theme.fontSizeBody
                                    font.weight: Font.Bold
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 1
                                color: Qt.rgba(1.0, 1.0, 1.0, 0.12)
                            }
                        }
                    }

                    Text {
                        visible: !accountStore.tokens || accountStore.tokens.length === 0
                        Layout.topMargin: 4
                        text: "No token program holdings found for active keystore"
                        color: Qt.rgba(1.0, 1.0, 1.0, 0.55)
                        font.family: theme.fontFamily
                        font.pixelSize: theme.fontSizeSmall
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        spacing: 12

                        Text {
                            text: "+ Add Token Holding"
                            color: addTokenMouseArea.containsMouse ? theme.borderActive : theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: Font.Bold

                            Behavior on color {
                                ColorAnimation {
                                    duration: 50
                                }
                            }

                            MouseArea {
                                id: addTokenMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: balanceCard.openAddTokenModal()
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: !!(accountStore.tokens && accountStore.tokens.length > 3)
                            text: "View all (" + ((accountStore.tokens && accountStore.tokens.length) || 0) + ") →"
                            color: viewAllTokensMouse.containsMouse ? theme.borderActive : theme.textPrimary
                            font.family: theme.fontFamily
                            font.pixelSize: theme.fontSizeSmall
                            font.weight: Font.Bold

                            Behavior on color {
                                ColorAnimation {
                                    duration: 50
                                }
                            }

                            MouseArea {
                                id: viewAllTokensMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: balanceCard.openTokenHoldingsModal()
                            }
                        }
                    }
                }

                // Expanding spacer so the card keeps generous hero proportions
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
    }
}
