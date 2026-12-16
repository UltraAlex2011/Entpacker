import QtQuick
import Quickshell
import Quickshell.Io

// The Entpacker's interface. Without an archive: the newest archives from
// ~/Downloads to pick from (or drag one into the window). With an archive:
// contents, target folder (editable), extract with progress; if it contains
// music, also "to Stopify" (~/.config/stopify/musik/<name>).
//
// Keys: Enter extract, m to Stopify, o open folder, Esc/q close.
// No background of its own: the host paints it (A-Shell: the notch).
Item {
    id: root

    // Contract (Werkstatt/Doku/Vertrag.md)
    property bool active: false
    property bool eingebettet: false
    property string argument: ""          // Archive passed on open
    readonly property string titel: "Entpacker"
    signal closeRequested()

    // The shell's colors (Stil.qml); "hot" = the palette's error tone, no fixed value
    readonly property color bg: Stil.bg
    readonly property color surface: Stil.surface
    readonly property color accent: Stil.accent
    readonly property color ink: Stil.text
    readonly property color muted: Stil.textMuted
    readonly property color line: Qt.rgba(muted.r, muted.g, muted.b, 0.35)
    readonly property color faint: Qt.rgba(ink.r, ink.g, ink.b, 0.05)
    readonly property color hot: Stil.m.error || Qt.lighter(accent, 1.6)
    readonly property string mono: Stil.mono

    readonly property string home: Quickshell.env("HOME")
    readonly property string py: Stil.ordner + "/py"
    readonly property string tool: Stil.ordner + "/entpacker.py"

    // ---- State ------------------------------------------------------------------
    property string archive: ""
    property var info: null
    property string phase: archive ? "laden" : "auswahl"   // pick, loading, ready, extracting, done, error
    property string message: ""
    property int done: 0
    property int total: 0
    property string currentFile: ""
    property string result: ""
    property string target: ""
    property var recent: []

    // As functions: onArchiveChanged runs before derived bindings have
    // caught up - load() has to compute directly from the new path
    function stamm(pfad) {
        return pfad.split("/").pop().replace(/\.(tar\.(gz|bz2|xz|zst)|tgz|tbz2|txz|tzst|zip|rar|7z|tar|gz|bz2|xz|zst|iso|cab|jar|apk)$/i, "");
    }
    function ordnerVon(pfad) {
        return pfad.substring(0, pfad.lastIndexOf("/"));
    }
    readonly property string baseName: stamm(archive)
    readonly property string dirName: ordnerVon(archive)
    readonly property string musicTarget: home + "/.config/stopify/musik/" + baseName

    onArchiveChanged: load()
    // New archive from outside (double click); without an argument the old one stays
    onArgumentChanged: if (argument) archive = argument
    onActiveChanged: if (active) forceActiveFocus()
    Component.onCompleted: { if (argument) archive = argument; else search.running = true; }

    function load() {
        if (!archive) return;
        info = null;
        phase = "laden";
        target = ordnerVon(archive) + "/" + stamm(archive);
        lister.command = [py, tool, "liste", archive];
        lister.running = true;
    }
    function extract(dest) {
        if (phase !== "bereit" && phase !== "fertig") return;
        if (info && info.passwort) { phase = "fehler"; message = "archive is password protected"; return; }
        done = 0; total = info ? info.dateien : 0; currentFile = ""; result = "";
        phase = "entpacken";
        worker.command = [py, tool, "entpacken", archive, dest];
        worker.running = true;
    }
    function openPath(p) { opener.command = ["xdg-open", p]; opener.running = true; }

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                const t = this.text.trim();
                if (t.startsWith("fehler")) { root.phase = "fehler"; root.message = t.slice(7); return; }
                try { root.info = JSON.parse(t); root.phase = "bereit"; }
                catch (e) { root.phase = "fehler"; root.message = "archive is not readable"; }
            }
        }
    }
    Process {
        id: worker
        stdout: SplitParser {
            onRead: data => {
                if (data.startsWith("fortschritt ")) {
                    const p = data.split(" ");
                    root.done = +p[1]; root.total = +p[2];
                    root.currentFile = p.slice(3).join(" ");
                } else if (data.startsWith("fertig ")) {
                    root.result = data.slice(7);
                    root.phase = "fertig";
                } else if (data.startsWith("fehler ")) {
                    root.message = data.slice(7);
                    root.phase = "fehler";
                }
            }
        }
    }
    Process {
        id: search
        command: [root.py, root.tool, "suchen", root.home + "/Downloads"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.recent = JSON.parse(this.text); } catch (e) {} }
        }
    }
    Process { id: opener }

    function size(b) {
        if (b >= 1073741824) return (b / 1073741824).toFixed(1) + " GB";
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB";
        if (b >= 1024) return Math.round(b / 1024) + " KB";
        return b + " B";
    }

    // ---- Keyboard ------------------------------------------------------------
    focus: true
    Keys.onPressed: event => {
        if (targetInput.activeFocus) return;
        const k = event.key;
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (phase === "auswahl" && recent.length) archive = recent[Math.max(0, pickList.currentIndex)].pfad;
            else extract(target);
        }
        else if (k === Qt.Key_M && info && info.audio > 0) extract(musicTarget);
        else if (k === Qt.Key_O && result) openPath(result);
        else if (k === Qt.Key_J || k === Qt.Key_Down) pickList.incrementCurrentIndex();
        else if (k === Qt.Key_K || k === Qt.Key_Up) pickList.decrementCurrentIndex();
        else if (k === Qt.Key_Escape || k === Qt.Key_Q) closeRequested();
        else return;
        event.accepted = true;
    }

    // ---- Building blocks ---------------------------------------------------------------
    component Mono: Text {
        color: root.ink
        font.family: root.mono
        font.pixelSize: Stil.fs(13)
        elide: Text.ElideRight
    }
    component Knopf: Rectangle {
        property string label: ""
        property bool primary: false
        signal clicked()
        width: knopfText.implicitWidth + 24
        height: 32
        color: primary ? (knopfHover.hovered ? Qt.lighter(root.accent, 1.15) : root.accent)
                       : (knopfHover.hovered ? root.faint : "transparent")
        border.width: primary ? 0 : 1
        border.color: root.line
        Mono {
            id: knopfText
            anchors.centerIn: parent
            text: parent.label
            color: parent.primary ? root.bg : root.ink
            font.bold: parent.primary
        }
        HoverHandler { id: knopfHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: parent.clicked() }
    }

    // Drag an archive into the window
    DropArea {
        anchors.fill: parent
        onDropped: drop => {
            if (drop.hasUrls && drop.urls.length) {
                root.archive = decodeURIComponent(String(drop.urls[0]).replace(/^file:\/\//, ""));
                drop.accept();
            }
        }
        Rectangle {
            anchors.fill: parent
            visible: parent.containsDrag
            color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.08)
            border.width: 2
            border.color: root.accent
            z: 10
        }
    }

    Mono {
        x: 16; y: 10
        text: "󰛫 extractor"
        color: root.accent
        font.pixelSize: Stil.fs(16)
        font.bold: true
    }

    // ================= Pick (no archive) ===========================================
    TermBox {
        anchors.fill: parent
        anchors.margins: 12
        anchors.topMargin: 36
        visible: root.phase === "auswahl"
        title: " archive in ~/Downloads "
        focused: true
        line: root.line; ink: root.accent

        Mono {
            id: dropHint
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "drag an archive into the window · or pick one below (enter)"
            color: root.muted
        }
        ListView {
            id: pickList
            y: dropHint.height + 12
            width: parent.width
            height: parent.height - y
            clip: true
            model: root.recent
            currentIndex: 0
            highlightMoveDuration: 0
            delegate: Rectangle {
                id: pick
                required property var modelData
                required property int index
                width: pickList.width
                height: 34
                color: ListView.isCurrentItem ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
                     : (pickHover.hovered ? root.faint : "transparent")
                Mono { x: 10; width: parent.width - 140; anchors.verticalCenter: parent.verticalCenter; text: "󰛫  " + pick.modelData.name }
                Mono { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: root.size(pick.modelData.groesse); color: root.muted }
                HoverHandler { id: pickHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.archive = pick.modelData.pfad }
            }
        }
        Mono {
            anchors.centerIn: pickList
            visible: root.recent.length === 0
            text: "no archives in ~/Downloads"
            color: root.muted
        }
    }

    // ================= Archive =====================================================
    Column {
        id: headCol
        visible: root.phase !== "auswahl"
        x: 16; y: 44
        width: parent.width - 32
        spacing: 6
        Mono { width: parent.width; text: root.archive.split("/").pop(); font.pixelSize: Stil.fs(26); font.bold: true }
        Mono {
            width: parent.width
            color: root.muted
            text: root.info
                ? root.info.art + " · " + root.info.dateien + " files · " + root.size(root.info.groesse)
                  + " → " + root.size(root.info.entpackt) + " extracted"
                  + (root.info.audio > 0 ? " · 󰝚 " + root.info.audio + " songs" : "")
                  + (root.info.passwort ? " · 󰌾 password" : "")
                : (root.phase === "laden" ? "reading archive …" : "")
        }
    }

    TermBox {
        id: contents
        visible: root.phase !== "auswahl"
        x: 12
        y: headCol.y + headCol.height + 10
        width: parent.width - 24
        height: parent.height - y - footer.height - 24
        title: " contents "
        meta: root.info && root.info.oben ? " 󰉋 " + root.info.oben + "/ " : ""
        line: root.line; ink: root.accent

        ListView {
            id: entries
            anchors.fill: parent
            clip: true
            model: root.info ? root.info.eintraege : []
            boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                id: ent
                required property var modelData
                readonly property var parts: modelData.name.split("/")
                width: entries.width
                height: 22
                Mono {
                    x: (ent.parts.length - 1) * 18
                    width: parent.width - x - 90
                    anchors.verticalCenter: parent.verticalCenter
                    text: (ent.modelData.ordner ? "󰉋 " : "󰈔 ") + ent.parts[ent.parts.length - 1]
                    color: ent.modelData.ordner ? root.accent : root.ink
                }
                Mono {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !ent.modelData.ordner
                    text: root.size(ent.modelData.groesse)
                    color: root.muted
                }
            }
        }
    }

    // ================= Target + buttons / progress =================================
    Column {
        id: footer
        visible: root.phase !== "auswahl"
        x: 16
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        width: parent.width - 32
        spacing: 10

        Row {
            width: parent.width
            spacing: 10
            visible: root.phase === "bereit" || root.phase === "laden"
            Mono { anchors.verticalCenter: parent.verticalCenter; text: "to"; color: root.muted }
            Rectangle {
                width: parent.width - 40
                height: 30
                color: "transparent"
                border.width: 1
                border.color: targetInput.activeFocus ? root.accent : root.line
                TextInput {
                    id: targetInput
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    text: root.target
                    onTextEdited: root.target = text
                    color: root.ink
                    selectionColor: root.accent
                    font.family: root.mono
                    font.pixelSize: Stil.fs(13)
                    Keys.onReturnPressed: { focus = false; root.forceActiveFocus(); root.extract(root.target); }
                    Keys.onEscapePressed: { focus = false; root.forceActiveFocus(); }
                }
            }
        }

        // Progress as a text bar
        Column {
            width: parent.width
            spacing: 4
            visible: root.phase === "entpacken" || root.phase === "fertig"
            Mono {
                width: parent.width
                textFormat: Text.StyledText
                elide: Text.ElideNone
                readonly property int cells: Math.floor(width / 8.5) - 8
                readonly property real frac: root.phase === "fertig" ? 1 : (root.total ? root.done / root.total : 0)
                readonly property int full: Math.round(frac * cells)
                text: "<font color='" + root.accent + "'>" + "█".repeat(full) + "</font><font color='" + root.line + "'>"
                    + "░".repeat(Math.max(0, cells - full)) + "</font> " + Math.round(frac * 100) + "%"
            }
            Mono {
                width: parent.width
                text: root.phase === "fertig" ? "󰄬 done → " + root.result : root.currentFile
                color: root.phase === "fertig" ? root.accent : root.muted
            }
        }

        Mono {
            visible: root.phase === "fehler"
            width: parent.width
            text: "󰅚 " + root.message
            color: root.hot
        }

        Row {
            spacing: 12
            Knopf {
                visible: root.phase === "bereit"
                primary: true
                label: "󰛫 extract"
                onClicked: root.extract(root.target)
            }
            Knopf {
                visible: root.phase === "bereit" && root.info && root.info.audio > 0
                label: "󰝚 to stopify (m)"
                onClicked: root.extract(root.musicTarget)
            }
            Knopf {
                visible: root.phase === "fertig"
                primary: true
                label: "󰉋 open folder (o)"
                onClicked: root.openPath(root.result)
            }
            Knopf {
                visible: root.phase === "fertig" || root.phase === "fehler"
                label: "close (q)"
                onClicked: root.closeRequested()
            }
        }
    }
}
