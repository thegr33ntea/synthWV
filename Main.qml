// Main.qml - The skeleton of the program. Initialises the sidebar, keybindings, etc.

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

    // tempporary copy from Preferences.qml
    readonly property bool isDark:
        sysPalette.window.hsvValue < 0.5

    SystemPalette {
               id: sysPalette
               colorGroup: SystemPalette.Active
           }

    color: sysPalette.window

    property var contextTrack: null
    property var results: []
    property var allTracks: []
    property int queue_current: -1
    property var selectedAlbum: null
    property var selectedPList: null

    function normaliseUrl(url) {
        if (url === undefined || url === null) {
            console.warn("normaliseUrl called with", url)
            console.trace()
            return ""
        }
        return decodeURIComponent(url.toString())
    }

    readonly property var favouriteSet: {
        const revision = db.favouritesRevision

        const map = {}
        const urls = db.favouriteUrls()

        for (let i = 0; i < urls.length; ++i)
            map[normaliseUrl(urls[i])] = true

        return map
    }

    readonly property var favouriteTracks: {
        const favSet = favouriteSet

        return allTracks.filter(track =>
            favSet[normaliseUrl(track.fileUrl)] === true
        )
    }

    // preferences for synthwv
    readonly property var theme: ["glass", "simple"]
    readonly property var sort_option: ["albums", "artist", "title", "duration", ""]
    readonly property var reverse: ["no", "yes"]

    // counts the total amount of times skipped
    property int skip_count: 0
    readonly property int skip_limit: musplay.duration > 105000 ? 12 : 8

    property var queue_list: []   // the queue currently being played

    property bool scanning: false
    property int scanDone: 0
    property int scanTotal: 0
    property string scanFile: ""
    property bool shuffle: false


    property string osName: (Qt.platform.os.charAt(0).toUpperCase() + Qt.platform.os.slice(1))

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
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/synthwv.ini"
        category: "Player"

        property string theme_mplay: "glass"
        property string song_sort: "album"
        property string reverse_enabled: "no"
        property url mus_dir: StandardPaths.writableLocation(StandardPaths.MusicLocation)

    }
    Settings {
        id: welcomescrn_settings
        category: "Misc"

        property string welcome_show: "true"
        // only in here for testing purposes, will not be present in a finished version

    }
    }

    // music player
    MusPlayerUI {
        id: musplay_ui
       // visible: musplay.mediaStatus !== MediaPlayer.NoMedia
        z: 97
    }


    Component.onCompleted: {
        applySongSort()
        window.albums = scanner.albums_set(songmodel.folder)
        window.results = window.allTracks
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

    function sortModeString() {
        const suffix = synthwv_pref_settings.reverse_enabled === "yes" ? "_revrs" : ""
        return synthwv_pref_settings.song_sort + suffix
    }

    // sorting mode
    function applySongSort() {
        scanner.sortMode(sortModeString())
        window.allTracks = scanner.search(songmodel.folder, "")
        window.results   = scanner.search(songmodel.folder, search_bar.text)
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
             musplay.audioOutput.device = mediaDevices.audioOutputs[index]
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
        window.skip_count++
        console.log("Went back by 10 seconds.")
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
        window.skip_count++
         console.log("Skipped ahead by 10 seconds.")
        console.log("Skips:", skip_count)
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
    }

    Menu {
        id: contMenu

        Menu {
            id: playlistMenu
            title: qsTr("Add to a playlist")

            Instantiator {
                id: pListInst
                model: db.playlists

                delegate: MenuItem {
                            required property var modelData

                            text: modelData.name

                            onTriggered: {
                                if (!window.contextTrack)
                                    return

                                db.addTrackToPlaylist(
                                    modelData.id,
                                    window.contextTrack.fileUrl.toString()
                                )
                            }
                        }

                onObjectAdded: function(index, object) {
                    playlistMenu.insertItem(index, object)
                }

                onObjectRemoved: function(index, object) {
                    playlistMenu.removeItem(object)
                }
            }
        }


        MenuItem {
            text: qsTr("Create new playlist…")

            // visible: db.playlists.length === 0

            onTriggered: {
                createpListDialog.open()
            }
        }

            MenuItem {
                id: queue_add
                text: qsTr("Add to queue")
                onTriggered: {
                console.log("Queue")
            }
            }
            MenuItem {
                id: fav

                readonly property bool isFav: {
                       if (!window.contextTrack)
                           return false

                       return window.favouriteSet[
                           window.normaliseUrl(window.contextTrack.fileUrl)
                       ] === true
                   }


                text: isFav
                      ? qsTr("Remove from favourites")
                      : qsTr("Add to favourites")

                onTriggered: {
                    if (!window.contextTrack) {
                        console.warn("No track was passed to the context menu")
                        return
                    }

                    db.setFavourite(window.contextTrack.fileUrl, !isFav)
                }
            }
            MenuItem {
                id: original_location
                text: qsTr("Show original location")

                onTriggered: {
                    if (window.contextTrack)
                        db.openFileLocation(window.contextTrack.fileUrl)
                }
            }
            }

    // what folder do you want to use?
    FolderDialog {
        id: folder_choose

        currentFolder: StandardPaths.writableLocation(
            StandardPaths.MusicLocation
        )

        title: qsTr("Select music folder")

        onAccepted: {
            synthwv_pref_settings.mus_dir = selectedFolder

            window.allTracks = scanner.search(songmodel.folder, "")
            window.results = scanner.search(songmodel.folder, search_bar.text)
            window.albums = scanner.albums_set(songmodel.folder)

            console.log("Folder:", selectedFolder)
            console.log("All tracks:", window.allTracks.length)
        }
    }

    // change image
    FileDialog {
        id: image_choose_plist
        property int playlistId: -1
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.heic)"]
        onAccepted: {
            if (playlistId === -1)
                createpListDialog.pendingImage = selectedFile.toString()
            else
                db.setPListImage(playlistId, selectedFile)
    }
}

    Dialog {
    id: createpListDialog
    title: qsTr("Create new playlist")
    modal: true
    implicitWidth: 350
    // implicitHeight: 125
    standardButtons: Dialog.Ok | Dialog.Cancel
    anchors.centerIn: parent

    property string pListName: ""
    property string pendingImage: ""

    contentItem: ColumnLayout {
        id: changeplist_contents
        // anchors.fill: parent
        TextField {
        id: pListNField
        Layout.fillWidth: true
        // height: createpListDialog.implicitHeight * 0.9
        placeholderText: qsTr("Enter the playlist name")
        selectByMouse: true

        onTextChanged: {
            createpListDialog.pListName = text
        }
        }
        Button {
            text: createpListDialog.pendingImage === "" ? qsTr("Choose image") : qsTr("Image selected")
            Layout.alignment: Qt.AlignHCenter
            onClicked: {
                 image_choose_plist.playlistId = -1   // -1 means "new playlist"
                 image_choose_plist.open()
               // root.invokeImgChange(modelData.id) // from PlaylistDisplay.qml
                    }
                }
    }

    onAccepted: {
    const name = pListName.trim()

        if (name.length > 0) {
            db.createPlaylist(name)
            console.log("Created playlist:", name)
        }

        pListName = ""
        pListNField.clear()
    }


    onRejected: {
        pListName = ""
        pListNField.clear()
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
                        window.selectedPList = null
                        window.selectedAlbum = albumData
                        mainTab.currentIndex = 5
                      }
                }

                SongList {
                    id: songlistView
                    onContShow: function(track) {
                         console.log("Context menu received track:", JSON.stringify(track))

                        window.contextTrack = track
                        contMenu.popup()
                    }
                }


                FavouritesList {
                    id: favouritesView
                }

                PlaylistDisplay {
                    id: playlistView
                    playlists: db.playlists
                   // image_choose_plist.pListId = modelData.id

                    onInvokeImgChange: function(playlistId) {
                        image_choose_plist.playlistId = playlistId
                        image_choose_plist.open()
                    }

                    onPlaylistSelected: function(pListData) {
                        window.selectedAlbum = null
                        window.selectedPList = pListData
                        mainTab.currentIndex = 5
                    }

                }

                Preferences {
                    id: preferencesView
                    devices: mediaDevices
                    output: musplay.audioOutput

                    // signals to apply certains settings
                    onGlassSel: synthwv_pref_settings.theme_mplay = "glass"
                    onSimpleSel: synthwv_pref_settings.theme_mplay = "simple"
                    // onQtSel: synthwv_pref_settings.theme_mplay = "vanilla"

                    reverseSort: synthwv_pref_settings.reverse_enabled === "yes"
                    onReverseToggled: function(enabled) {
                                               synthwv_pref_settings.reverse_enabled = enabled ? "yes" : "no"
                                               window.applySongSort()
                        }

                    onFolderRequested: folder_choose.open()
                    currentFolder: synthwv_pref_settings.mus_dir

                    songSort: synthwv_pref_settings.song_sort
                    onSongSortChosen: function(mode) {
                        synthwv_pref_settings.song_sort = mode
                        window.applySongSort()
                    }
                }

                AlbumPage {
                    id: albumPage
                    albumData: window.selectedAlbum
                    pListData: window.selectedPList

                    onContShow: function(track) {
                         console.log("Context menu received track:", JSON.stringify(track))

                        window.contextTrack = track
                        contMenu.popup()
                    }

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

        leftPadding: 5
        rightPadding: 5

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
        color: isDark  ? "#232323" : "#FFFFFF"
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
        folder: synthwv_pref_settings.mus_dir
        showDirs: false
        caseSensitive: false
        nameFilters: ["*.wav", "*.flac", "*.mp3", "*.m4a", "*.ogg", "*.ogx", "*.oga", "*.aiff", "*.aif", "*.opus", "*.wma"]
    }

    MediaPlayer {
        id: musplay

        property int lastPos: 0
        onSourceChanged: lastPos = 0

        // counts each completed loop (EndOfMedia doesn't fire between loops)
        onPositionChanged: {
            if (loops !== 1 && duration > 0
                    && lastPos > duration - 3000
                    && position < lastPos
                    && position < 1500) {
                console.log("Loop completed, counting play")
                db.incrementPlayCount(source)
            }
            lastPos = position
        }

        onMediaStatusChanged: {
            console.log("Media status:", mediaStatus,
                        "| Position:", position,
                        "| Duration:", duration,
                        "| Current track:", window.queue_current,
                        "| Skips:", skip_count)
            // console.log(skip_count)

            if (mediaStatus === MediaPlayer.EndOfMedia) {
                if (skip_count > skip_limit) {
                    console.log("You skipped the track for more than", skip_limit + " times. The play count will not increment.")
                } else {
                    skip_count = 0
                    db.incrementPlayCount(source)
                }
                window.playAt(window.queue_current + 1)
            }

            if (mediaStatus === MediaPlayer.InvalidMedia) {
                console.error("INVALID MEDIA:", errorString, "| Source:", source)
            }
        }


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
            visible: welcomescrn_settings.welcome_show === "true"
            initialItem: Welcome {

            // copy from preferences
            onGlassSel: synthwv_pref_settings.theme_mplay = "glass"
            onSimpleSel: synthwv_pref_settings.theme_mplay = "simple"
           // [UNUSED] onQtSel: synthwv_pref_settings.theme_mplay = "vanilla"

            // opens the dialogue to select folder
            onFolderRequested: folder_choose.open()

            // disable welcome screen after it's done
            onFinished:  welcomescrn_settings.welcome_show = "false"
            }
            anchors.fill: parent
        }

}
