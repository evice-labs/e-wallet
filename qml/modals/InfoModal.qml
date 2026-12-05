import QtQuick
import "../controls"
import "../views"

ModalOverlay {
    id: infoModal

    title: "Information"
    dialogWidth: 480
    dialogHeight: 400

    property var infoData: null

    function showInfo(infoObj) {
        infoData = infoObj;
        title = (infoObj && infoObj.title) ? infoObj.title : "Information";
        open();
    }

    InfoSections {
        anchors.fill: parent
        info: infoModal.infoData
    }
}
