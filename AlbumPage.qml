
// AlbumPage.qml - The album and a list of its songs. It is also utilised to show the playlist and it's songs

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: root
    property var albumData: null
    property var pListData: null
   // property var pListSel: null

    readonly property bool isPlaylist: root.pListData !== null

    property color artwork_colour: "#808080"

    // passes track
    signal contShow(var track)

    Behavior on artwork_colour {
        ColorAnimation { duration: 500 }
    }

    // for simple style
    property color textColour: synthwv_pref_settings.theme_mplay === "simple"
                               ? window.palette.windowText
                               : "#FFFFFF"


    // Track currently selected for playback.
    // Using fileUrl keeps the highlight stable when the model is rebuilt.
    property string currentTrackUrl: ""


    signal returngrid()

    function trackPath(url) {
        if (url === undefined || url === null)
            return ""

        var value = url.toString()

        // Convert file:/// URLs into normal filesystem paths.
        if (value.startsWith("file://"))
            value = decodeURIComponent(value.replace(/^file:\/\//, ""))

        return value
    }

    // tracks
    property var tracks: {
    if (isPlaylist) {
        if (!pListData || !window.allTracks)
            return []

        // Refresh when playlist contents change.
        var playlistSnapshot = db.playlists

        // Retrieve ordered file URLs.
        var urls = db.playlistTracks(pListData.id)
        var out = []

        for (var i = 0; i < urls.length; i++) {
            var playlistUrl = root.trackPath(urls[i])
            var found = false

            for (var j = 0; j < window.allTracks.length; j++) {
                var libraryTrack = window.allTracks[j]

                if (root.trackPath(libraryTrack.fileUrl) === playlistUrl) {
                    console.log("MATCH FOUND:", libraryTrack.title)

                    out.push({
                        track: libraryTrack,
                        index: j
                    })

                    found = true
                    break
                }
            }

            if (!found)
                console.log("NO MATCH for playlist URL:", playlistUrl)
        }

        return out
    }

    // Normal album handling.
    if (!albumData || !albumData.tracks || !window.results)
        return []

    var albumTracks = []

    for (var a = 0; a < albumData.tracks.length; a++) {
        var t = albumData.tracks[a]
        var idx = -1

        for (var b = 0; b < window.results.length; b++) {
            if (window.results[b].fileUrl.toString() ===
                    t.fileUrl.toString()) {
                idx = b
                break
            }
        }

        if (idx >= 0) {
            albumTracks.push({
                track: t,
                index: idx
            })
        }
    }

    return albumTracks
}
    // Blurred artwork background ("glass" theme).
    Rectangle {
        id: background
        anchors.fill: parent
        z: -1

        visible: synthwv_pref_settings.theme_mplay === "glass"

        Image {
            id: album_bg
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            source: root.isPlaylist
                    ? ""
                    : albumData ? albumData.cover : ""
            sourceSize: Qt.size(64, 64)
            asynchronous: true
            cache: true
            visible: false
        }

        MultiEffect {
            id: blurPass
            anchors.fill: parent
            source: album_bg
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 96
            blurMultiplier: 3.75
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.38
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                id: album_square

                Layout.fillWidth: false
                Layout.preferredHeight: 125
                Layout.preferredWidth: 125
                Layout.maximumHeight: 150
                Layout.maximumWidth: 150
                Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                Layout.margins: 20

                layer.enabled: true
                layer.smooth: true

                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: albumart_corners
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }

                radius: 10
                clip: true
                color: "#353535"

                Image {
                    id: album_art
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    source: root.isPlaylist
                            ? ""
                            : albumData ? albumData.cover : ""
                }

                // Rounded-corner mask.
                Rectangle {
                    id: albumart_corners
                    anchors.fill: parent
                    radius: 10
                    visible: false
                    color: "white"
                    layer.enabled: true
                    antialiasing: true
                }

                // Loading placeholder.
                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    color: "#353535"
                    visible: album_art.status !== Image.Ready

                    Label {
                        anchors.centerIn: parent
                        font.pixelSize: 48
                        color: "white"
                        antialiasing: true
                        text: "♪"
                    }
                }
            }

            // Year, album title and artist.
            ColumnLayout {
                id: album_info

                Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                Layout.topMargin: 20
                Layout.leftMargin: 1
                Layout.fillWidth: true
                spacing: 2

                Label {
                    id: year_label
                    visible: !root.isPlaylist
                    text: root.isPlaylist
                              ? ""
                              : root.albumData && root.albumData.year
                                ? root.albumData.year
                                : "Eon"
                color: root.textColour
                    font.pixelSize: 14
                }

                Label {
                    id: album_label
                    text: root.isPlaylist
                             ? root.pListData.name
                             : root.albumData
                               ? root.albumData.album
                               : "No album selected"

                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.bold: true
                    font.pixelSize: 18
                    color: root.textColour
                }

                Label {
                    text: root.isPlaylist
                          ? qsTr("Playlist")
                          : root.albumData
                            ? root.albumData.artist
                            : "???"

                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: 16
                    color: root.textColour
                }

                RowLayout {

                    id: playback

                    spacing: 25
                    Layout.topMargin: 10


                    Item {
                        id: play_button

                        width: 25
                        height: 25

                        Image {
                            id: play_icon

                            anchors.fill: parent

                            source: "resources/play.svg"

                            sourceSize: Qt.size(25, 25)
                            fillMode: Image.PreserveAspectFit
                            visible: false
                        }

                        MultiEffect {
                            anchors.fill: parent

                            source: play_icon

                            brightness: 1.0
                            colorization: 1.0
                            colorizationColor: window.textColour
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                window.shuffle = false
                                if (root.tracks.length === 0)
                                    return

                                root.currentTrackUrl = root.tracks[0].track.fileUrl

                                var list = root.tracks.map(function(t) {
                                    return t.track
                                })

                                window.playQueue(0, list)
                            }
                        }
                    }

                Item {
                    id: shuffle

                    width: 25
                    height: 25

                    Image {
                        id: shuffle_button

                        anchors.fill: parent

                        source: "resources/shuffle.svg"

                        sourceSize: Qt.size(25, 25)
                        fillMode: Image.PreserveAspectFit
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: parent

                        source: shuffle_button

                        brightness: 1.0
                        colorization: 1.0
                        colorizationColor: window.textColour
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor

                        onClicked: {

                            if (root.tracks.length === 0)
                                   return

                               var list = root.tracks.map(function(t) {
                                   return t.track
                               })

                               var start = Math.floor(Math.random() * list.length)

                               root.currentTrackUrl = list[start].fileUrl
                               window.shuffle = true
                               window.playQueue(start, list)

                        }
                    }
                }
                }

            }
        }

        // List of songs.
        ListView {
            id: tracklist

            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true
            bottomMargin: 125


            model: root.tracks

            // Don't automatically highlight the first track.
            currentIndex: -1

            delegate: ItemDelegate {
                id: songs

                width: ListView.view.width
                height: 42

                font.pixelSize: 13

                // Highlight based on the actual playing track,
                // not ListView.currentIndex.

                highlighted: {
                    if (window.queue_current < 0 ||
                        window.queue_current >= window.queue_list.length)
                        return false

                    var playingTrack = window.queue_list[window.queue_current]

                    return playingTrack.fileUrl.toString() ===
                           modelData.track.fileUrl.toString()
                }

                background: Rectangle {
                    radius: 10
                   // anchors.fill: true
                    anchors.margins: 15
                    color: songs.highlighted ? "#33ffffff"
                         : songs.hovered ? "#22ffffff"
                         : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                }

                // Play song.
                onClicked: {
                    root.currentTrackUrl = modelData.track.fileUrl

                    var list = root.tracks.map(function(t) {
                        return t.track
                    })

                    window.playQueue(index, list)
                }

                contentItem: RowLayout {
                    Label {
                        Layout.leftMargin: 10
                        Layout.preferredWidth: 30

                        text: index + 1
                        visible: !root.isPlaylist
                        color: root.textColour
                    }

                    // title of the track, duh.
                    ColumnLayout {
                    Label {
                        id: track_title
                        text: modelData.track.title

                        Layout.leftMargin: root.isPlaylist ? 15 : 0

                        Layout.fillWidth: true

                        elide: Text.ElideRight
                        color: root.textColour
                        font.bold: true
                    }

                    // only shows if the user is vieweing a playlist or the contributing artists tag doesn't match the album artist
                    Label {
                        id: artist_name
                        text: modelData.track.artist || "Unknown artist"

                        Layout.leftMargin: root.isPlaylist ? 15 : 0

                        visible: {
                            if (root.isPlaylist)
                                return true

                            if (!root.albumData || !modelData.track.artist)
                                return false

                            return modelData.track.artist.trim().toLowerCase()
                                   !== root.albumData.artist.trim().toLowerCase()
                        }

                        Layout.fillWidth: true

                        elide: Text.ElideRight
                        color: root.textColour
                        font.pixelSize: 12
                    }

                    }

                /*
                    // the song's play count, adopted from SongList.qml
                    Label {
                        id: playcount
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 13
                        opacity: 0.7

                        readonly property int plays: {
                            db.revision
                            return db.playCount(modelData.fileUrl)
                        }

                        // only shows up when the song is played
                        visible: plays > 0

                        text: String(plays)


                        leftPadding: 10
                        rightPadding: 10
                        topPadding: 4
                        bottomPadding: 4
                        Layout.alignment: Qt.AlignVCenter


                        background: Rectangle {

                            radius: 15
                            color: Qt.alpha(sysPalette.highlight, 0.49)
                        }
                    }
                    */

                    // duration of the track
                    Label {
                        Layout.alignment: Qt.AlignRight
                        Layout.rightMargin: 15

                        color: root.textColour
                        text: window.formatTime(modelData.track.duration)
                    }
                }

                // Pointing-hand cursor without eating clicks.
                MouseArea {
                    anchors.fill: songs
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.NoButton
                }

                TapHandler {
                    // show something if right click
                    acceptedButtons: Qt.RightButton
                    onTapped: {
                            root.contShow(songs.modelData)
                        }
                }

            }
        }
    }
}
