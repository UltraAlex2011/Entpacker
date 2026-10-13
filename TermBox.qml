import QtQuick

// Terminal-Rahmen: 1-px-Linie, Titel und Zusatz in der oberen Kante (wie
// ncurses-Boxen). Die Kante hat dort eine echte Luecke statt eines Flickens
// in Hintergrundfarbe - so sitzt der Rahmen auf jedem Material (Glas, Schwarz,
// deckend), auch eingebettet in die Notch.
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
    // Luecken in der oberen Kante: [von, bis]
    readonly property real titelVon: 12
    readonly property real titelBis: title !== "" ? titelVon + titleText.implicitWidth + 12 : titelVon
    readonly property real metaVon: meta !== "" ? width - 12 - metaText.implicitWidth - 12 : width
    readonly property real metaBis: meta !== "" ? width - 12 : width

    component Linie: Rectangle { color: box.kante }

    // obere Kante in drei Stuecken um Titel und Zusatz herum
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
