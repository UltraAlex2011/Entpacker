import QtQuick

// Terminal frame: 1 px line, title and extra text in the top edge (like
// ncurses boxes). The edge has a real gap there instead of a patch in the
// background color - so the frame sits on any material (glass, black,
// opaque), also when embedded in the notch.
Item {
    id: box

    property string title: ""
    property string meta: ""
    property color line: Stil.textMuted
    property color ink: Stil.text
    property bool focused: false
    property string fontFamily: Stil.mono
    default property alias content: inner.data

    readonly property color kante: focused ? ink : line
    readonly property real oben: 8
    // Gaps in the top edge: [from, to]
    readonly property real titelVon: 12
    readonly property real titelBis: title !== "" ? titelVon + titleText.implicitWidth + 12 : titelVon
    readonly property real metaVon: meta !== "" ? width - 12 - metaText.implicitWidth - 12 : width
    readonly property real metaBis: meta !== "" ? width - 12 : width

    component Linie: Rectangle { color: box.kante }

    // top edge in three pieces around the title and extra text
    Linie { x: 0; y: box.oben; width: box.titelVon; height: 1 }
    Linie { x: box.titelBis; y: box.oben; width: Math.max(0, box.metaVon - box.titelBis); height: 1 }
    Linie { x: box.metaBis; y: box.oben; width: Math.max(0, box.width - box.metaBis); height: 1 }
    Linie { x: 0; y: box.oben; width: 1; height: box.height - box.oben }
    Linie { x: box.width - 1; y: box.oben; width: 1; height: box.height - box.oben }
    Linie { x: 0; y: box.height - 1; width: box.width; height: 1 }

    Text {
        id: titleText
        x: box.titelVon + 6
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: box.oben
        visible: box.title !== ""
        text: box.title
        color: box.kante
        font.family: box.fontFamily
        font.pixelSize: Stil.fs(13)
        font.bold: box.focused
    }

    Text {
        id: metaText
        x: box.metaVon + 6
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: box.oben
        visible: box.meta !== ""
        text: box.meta
        color: box.line
        font.family: box.fontFamily
        font.pixelSize: Stil.fs(13)
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.topMargin: 18
        anchors.margins: 10
    }
}
