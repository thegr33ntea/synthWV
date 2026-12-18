// Main.qml - The skeleton of the program. Hosts the sidebar, keybindings, the about dialogue, etc.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Qt.labs.folderlistmodel
import QtQuick.Dialogs
import QtCore
import QtMultimedia


ApplicationWindow {
    id: window
    /*
    width: 640
    height: 480
    */
    minimumWidth: 640
    minimumHeight: 480

    visible: true
    // font.family: ""
    title: qsTr("synthWV")
    property color artwork_colour: "#808080"
    Behavior on artwork_colour {
    ColorAnimation { duration: 500 }
            }
    property bool hasEmbeddedArt: false
    property int artRevision: 0


    property color slider_colour: "#808080"

    // theme
    // property bool useGradient: synthhwv_pref_settings.theme === "simple"
     // property bool useBlur: synthhwv_pref_settings.theme === "glass"

    // if the gradient has a light colour, white. if not, dark grey.
    property color textColour: {
        if (synthwv_pref_settings.theme_mplay === "glass") {
            "#D3D3D3"
        } else if (synthwv_pref_settings.theme_mplay === "simple") {
            artwork_colour.hslLightness > 0.68 ? "#232323" : "#D3D3D3"
        } else {
            "#D3D3D3" // Standard fallback color if theme is neither "glass" nor "simple"
        }
    }

    property bool lightMode: Application.styleHints.colorScheme === Qt.Light
    property color reallyDark: "#1f1f1f"
    property color dark: "#262626"
    property color reallyLight: "#e7e7e7"
    property color light: "#e0e0e0"
    property var results: []
    property int queue_current: -1
    property var selectedAlbum: null

    // preferences for synthwv
    readonly property var theme: ["glass", "simple", "vanilla"]

    property var queue_list: []   // the queue currently being played

    property bool scanning: false
    property int scanDone: 0
    property int scanTotal: 0
    property string scanFile: ""
    // property bool shuffle: false

    function startScan() {
        scanDone = 0
        scanTotal = 0
        scanFile = ""
        scanning = true
        if (welcomescrn_settings.welcome_show !== "true")
            scanDialog.open()
        scanner.scanAsync(songmodel.folder)
    }

    // start a new queue; uses all results unless a list is given
    function playQueue(i, list) {
        var src = (list !== undefined) ? list : results
        if (shuffle && src.length > 0) {
               var first = src[i]
               var rest = src.filter(function(_, idx) { return idx !== i })
               queue_list = [first].concat(shuffleQueue(rest))
               playAt(0)
           } else {
               queue_list = src
               playAt(i)
           }
    }

    // shuffle queue
    function shuffleQueue(arr) {
        var a = arr.slice()
        for (var i = a.length - 1; i > 0; i--) {
            var j = Math.floor(Math.random() * (i + 1))
            var tmp = a[i]
            a[i] = a[j]
            a[j] = tmp
        }
        return a
    }

    property var queue_original: []

    onShuffleChanged: {
        if (queue_list.length === 0 || queue_current < 0)
            return

        var current = queue_list[queue_current]

        if (shuffle) {
            // remember the order, reshuffle everything after
            queue_original = queue_list.slice()
            var rest = queue_list.filter(function(_, idx) { return idx !== queue_current })
            queue_list = [current].concat(shuffleQueue(rest))
            queue_current = 0
        } else if (queue_original.length > 0) {
            // restore the original order and find where the current track sits in it
            queue_list = queue_original
            var idx = queue_list.findIndex(function(t) {
                return t.fileUrl.toString() === current.fileUrl.toString()
            })
            queue_current = idx >= 0 ? idx : 0
        }
    }

    // move within the current queue (next/previous/auto-advance)
    function playAt(i) {

        if (i < 0 || i >= queue_list.length)
            return
        console.log("playAt", i, "of", queue_list.length, queue_list[i].fileUrl)

        queue_current = i
        musplay.source = queue_list[i].fileUrl
        musplay.play()
    }

    // scan for albums
    property var albums: []
    property string searchQuery: ""

    property var filteredAlbums: {
        var q = searchQuery.trim().toLowerCase()
        if (q === "")
            return albums
        return albums.filter(function(a) {
            return (a.album  || "").toLowerCase().indexOf(q) !== -1
                || (a.artist || "").toLowerCase().indexOf(q) !== -1
        })
    }

    Item {
    id: settings
    Settings {
        id: synthwv_pref_settings
        category: "Player"

        property string theme_mplay: "glass"

    }
    Settings {
        id: welcomescrn_settings
        category: "Misc"

        property string welcome_show: "true"

    }
    }

    // music player
    MusPlayerUI {
        id: musplay_ui
        z: 97
    }


Component.onCompleted: {
    window.results = scanner.search(songmodel.folder, "")
    window.albums = scanner.albums_set(songmodel.folder)
}


    /* converts time from ms to mins and seconds respectively
     m = mins, s = seconds

        */
    function formatTime(ms) {
        var total = Math.floor(ms / 1000)
        var m = Math.floor(total / 60)
        var s = total % 60
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    property int timeSkip: musplay.duration > 390000 ? 20000 : 10000

    // use current audio ouput device
    MediaDevices {
    id: mediaDevices
        }

        ComboBox {
         id: audioDeviceSelector

            model: mediaDevices.audioOutputs
         textRole: "description"

         onActivated: (index) => {
             audioOutput.device = mediaDevices.audioOutputs[index]
         }
    }

    Connections {
        target: musplay
        function onSourceChanged() {
            Qt.callLater(musplay.albumart.updateArt)
        }
    }

    Item {
    id: shortcuts
    // detect space key press
    Shortcut {
    id: space_muscontrol
    sequence: "Space"
    enabled: !search_bar.activeFocus
    context: Qt.ApplicationShortcut
    onActivated: {
    if (musplay.playbackState === MediaPlayer.PlayingState) {
    musplay.pause()
        console.log("Pause via. spacebar")
 } else if (musplay.playbackState === MediaPlayer.PausedState) {
    musplay.play()
        console.log("Resume via. spacebar")
         }
    }
}

    // detect f1 key press
    /*
    Shortcut {
    id: menu_f1

    sequence: "F1"
    context: Qt.ApplicationShortcut
    onActivated: {
        menubar_swv.visible = !menubar_swv.visible

         console.log("F1 pressed")
         console.log("Menu bar visible:", menubar_swv.visible)
        }
    }
    */

    Item {
    id: muscontrols
    enabled: !(mainTab.currentIndex === 4 || mainTab.currentIndex === 5)
    // queue goes forward
    Shortcut {
    id: forward_muscontrol

    sequence: "]"
    context: Qt.ApplicationShortcut
    onActivated: {
        window.playAt(window.queue_current + 1)

         console.log("] pressed")
         console.log("FORWARD")
        }
    }

    // now queue goes backward
    Shortcut {
    id: backward_muscontrol

    sequence: "["
    context: Qt.ApplicationShortcut
    onActivated: {
        window.playAt(window.queue_current - 1)

         console.log("[ pressed")
         console.log("FORWARD")

        }
    }

    // reverse by 10s
    Shortcut {
    id: rewind_muscontrol

    sequence: "Left"
    context: Qt.ApplicationShortcut
    onActivated: {
        if (musplay.seekable) {
        let mstoAdd = timeSkip
        let posNow = Math.max(0, musplay.position - mstoAdd)

        musplay.position = posNow
        }

         console.log("< pressed")
         console.log("REWIND")
        }
    }

    // forward by 10s
    Shortcut {
    id: future_muscontrol

    sequence: "Right"
    context: Qt.ApplicationShortcut
    onActivated: {
        if (musplay.seekable) {
        let mstoAdd = timeSkip
        let posNow = Math.min(musplay.duration, musplay.position + mstoAdd)

        musplay.position = posNow
        }

         console.log("> pressed")
         console.log("FORWARD")
        }
    }


    // keybinding to search for a song
    Shortcut {
    id: search_mus

    sequence: "Ctrl+F"
    context: Qt.ApplicationShortcut

    enabled: mainTab.currentIndex !== 5

    onActivated: {
        if (!search_bar.visible) {
            search_bar.focus = true
            search_bar.visible = true
        }
        else if (search_bar.visible) {
            search_bar.visible = false
            search_bar.forceActiveFocus()
        }
        }
    }
 }

    Dialog {
        id: infodiag
        title: qsTr("About synthWV")
        anchors.centerIn: Overlay.overlay
           width: 400
           height: 225
           font.pixelSize: 12

           Column {
               spacing: 10
               anchors.centerIn: parent
               Label {
                   id: progtitle
                   text: qsTr("synthWV by greentea")
                   font.bold: true
               }
           Label {
               id: desc
               text: qsTr("A jam-packed music player for Linux.")
           }
           Label {
               id: ver
               text: "(v1.0) Liverpool, Alpha 20261215"
           }

           Label {
               id: achtung_proto
               text: qsTr("As with every alphas, nearly everything here may be VERY rough.\nBut hey, I am sure things will be better in the final version!")
               wrapMode: Text.WordWrap
           }
           Button {
               id: okbutton
               text: qsTr("OK")
               onClicked: {
                   infodiag.close()
               }
           }
           }
           }
    }

    // commented out in the public source code; will be removed entirely once near completion
   /*  menuBar: MenuBar {
        id: menubar_swv
        visible: false

        Menu {

            title: qsTr("&File")
            Action {
                text: qsTr("&Select other folder")
                onTriggered: {
                    folderdial.open()
                }
            }

            Action {
                text: qsTr("&Quit")
                onTriggered: {
                    window.close()
                }
            }

        }

        Menu {
            title: qsTr("&Help")
            Action {
                text: qsTr("&About synthWV")
                onTriggered: {
                    infodiag.open()
                }
            }
        }
    }
    */

    FolderDialog {
        id: folderdial

        currentFolder: StandardPaths.writableLocation(
            StandardPaths.MusicLocation
        )

        title: qsTr("Select music folder")

        onAccepted: {
            songmodel.folder = selectedFolder
            window.results = scanner.search(songmodel.folder, search_bar.text)
            window.albums = scanner.search(songmodel.folder, search_bar.text)

            console.log("Folder: " + selectedFolder)
            // console.log("Songs found: " + window.results.length)
        }
    }

    // SIDE BAR
   SideTabBar {
        id: sidebar
        z: 96
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        visible: true
        // anchors.bottomMargin: 105
        property int current: 0

        onAlbumClick: mainTab.currentIndex = 0
        onSongsClick: mainTab.currentIndex = 1
        onFavClick: mainTab.currentIndex = 2
        onPlLstClick: mainTab.currentIndex = 3
        onPrefCall: mainTab.currentIndex = 4
    }

        Page {
            id: album_page
            z: 1
            anchors.fill: parent

            // the sidebar
            StackLayout {
                id: mainTab

                x: sidebar.width
                y: 0
                width: Math.max(0, parent.width - sidebar.width)
                height: parent.height

              /*  anchors.left: sidebar.right
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                */

                currentIndex: 0

                // list of things that would be displayed in
                AlbumDisplay {
                    id: albumDisplayView
                    albums: window.filteredAlbums

                    onAlbumSelected: function(albumData) {
                          window.selectedAlbum = albumData
                          mainTab.currentIndex = 5
                      }
                }

                SongList {
                    id: songlistView
                }


                FavouritesList {
                    id: favouritesView
                }

                PlaylistDisplay {
                    id: playlistView
                }

                Preferences {
                    id: preferencesView
                    devices: mediaDevices
                    output: musplay.audioOutput

                    // signals to apply certains settings
                    onGlassSel: synthwv_pref_settings.theme_mplay = "glass"
                    onSimpleSel: synthwv_pref_settings.theme_mplay = "simple"
                    onQtSel: synthwv_pref_settings.theme_mplay = "vanilla"

                    onFolderRequested: folderdial.open()
                }

                AlbumPage {
                    id: albumPage
                    albumData: window.selectedAlbum
                }

            }
        }

    TextField {
        z: 96
        id: search_bar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 65
        anchors.rightMargin: 65
        anchors.topMargin: 30

        height: 40
        font.pixelSize: 14

       // enabled: mainTab.currentIndex !== 5

        placeholderText: qsTr("Search for a song or an album")
        wrapMode: TextEdit.Wrap
        selectByMouse: true
        color: textColour

       /* width: 150
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 10 */

        visible: false

        readOnly: !visible

        onVisibleChanged: {
                if (!visible)
                { focus = false

                }
            }

        placeholderTextColor: Qt.alpha(window.textColour, 0.75)
    onTextChanged: {
        searchTimer.restart()
        var extensions =  ["wav", "flac", "mp3", "m4a", "ogg", "*.ogx", "*.oga", "aiff", "aif", "opus", "wma"]
        songmodel.nameFilters = extensions.map(function(e) {return "*" + text + "*." + e })
    }
    }


    Item  {
        id: dim_bg_search
        anchors.fill: parent
        z: 95
        visible: search_bar.visible


        Rectangle {
        anchors.fill: parent
        color: "#232323"
        opacity: 0.35
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.ArrowCursor
            onClicked: search_bar.visible = false
        }
    }


    // search tier

    Timer {
        id: searchTimer
        interval: 100
        onTriggered: {

            window.searchQuery = search_bar.text
            window.results = scanner.search(songmodel.folder, search_bar.text)
    }
    }

    // filters so that only popular music file formats can show
    FolderListModel {
        id: songmodel
        folder: StandardPaths.writableLocation(StandardPaths.MusicLocation)
        showDirs: false
        caseSensitive: false
        nameFilters: ["*.wav", "*.flac", "*.mp3", "*.m4a", "*.ogg", "*.ogx", "*.oga", "*.aiff", "*.aif", "*.opus", "*.wma"]
    }

    MediaPlayer {
        id: musplay

        // Only advance when the player confirms that playback ended.
        onMediaStatusChanged: {
            console.log("Media status:", mediaStatus,
                        "| Position:", position,
                        "| Duration:", duration,
                        "| Current track:", window.queue_current)

            if (mediaStatus === MediaPlayer.EndOfMedia) {
                console.log("Track completed. Advancing queue.")
                db.incrementPlayCount(source)
                window.playAt(window.queue_current + 1)
            }

            if (mediaStatus === MediaPlayer.InvalidMedia) {
                console.error("INVALID MEDIA:",
                              errorString,
                              "| Source:", source)
            }
        }

        // Report playback errors separately.
        onErrorOccurred: function(error, errorString) {
            console.error("Playback error:", error, errorString)
        }

        audioOutput: AudioOutput {
            volume: 1.0
        }

        onMetaDataChanged: {
            var img = metaData.value(MediaMetaData.CoverArtImage)

            if (img === undefined || img === null)
                img = metaData.value(MediaMetaData.ThumbnailImage)

            if (img !== undefined && img !== null && artHelper.setImage(img)) {
                window.artRevision++
                window.hasEmbeddedArt = true
                window.artwork_colour = artHelper.averageColor()
            } else {
                window.hasEmbeddedArt = false
            }
        }
    }

    // only appears on first start
    StackView {
            id: start_page
            z: 100
            MouseArea {
                anchors.fill: parent
            }

            // initialItem: Main
            visible:  welcomescrn_settings.welcome_show === "true"
            initialItem: Welcome {

            // copy from preferences
            onGlassSel: synthwv_pref_settings.theme_mplay = "glass"
            onSimpleSel: synthwv_pref_settings.theme_mplay = "simple"
            onQtSel: synthwv_pref_settings.theme_mplay = "vanilla"

            // opens the dialogue to select folder
            onFolderRequested: folderdial.open()

            // disable welcome screen after it's done
            onFinished:  welcomescrn_settings.welcome_show = "false"
            }
            anchors.fill: parent
        }

}
