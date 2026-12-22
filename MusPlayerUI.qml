// MusPlayerUI.qml  - The music player interface

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Qt.labs.folderlistmodel
import QtCore
import QtMultimedia
import Qt.labs.settings

// OVERALL NOW PLAYING/MUSIC PLAYER UI

// copied over from main
Item {
id: musplayer
visible: mainTab.currentIndex !== 4
anchors.fill: parent
z: 5

FolderListModel {
    id: albumart_model
    caseSensitive: false
    folder: musplay.source.toString() !== ""
                ? musplay.source.toString().replace(/\/[^\/]*$/, "")
                : ""
    nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG", "*.WEBP"]
    showDirs: false
    onStatusChanged: if (status === FolderListModel.Ready) albumart.updateArt()
    onCountChanged: albumart.updateArt()
}

property var currentSong: (window.queue_current >= 0 && window.queue_current < window.results.length)
                          ? window.results[window.queue_current]
                          : null


/* Button {
    id: player_toggle

    z: 10

    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: 20
    anchors.bottomMargin: 125
    anchors.margins: 10
    Layout.minimumHeight: 50

    text: musicplayer_ui.visible
          ? "HIDE"
          : "SHOW"

    onClicked: {
        if (musicplayer_ui.visible) {
        musicplayer_ui.visible = false
        player_toggle.anchors.bottomMargin = 0
        } else {
        musicplayer_ui.visible = true
            player_toggle.anchors.bottomMargin = 125
    }
}
} */
Item {
    id: musicplayer_ui
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 95
    z: 2
    visible: true

    MouseArea {
    anchors.fill: parent
    }


    // Background gradient, a part of the simple option
    Rectangle {
        id: player_background_gradient
        anchors.bottom: parent.bottom
        width: parent.width
        height: 110
        z: 0
        visible: synthwv_pref_settings.theme_mplay === "simple"

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: window.artwork_colour
            }
            GradientStop {
                position: 1.0
                color: Qt.darker(window.artwork_colour, 2)
            }
        }
    }

    Rectangle {
        id: player_background_blur
        anchors.bottom: parent.bottom
        width: parent.width
        height: 110
        z: 0
        color: "#000000"
        opacity: 1
        clip: true
        visible: synthwv_pref_settings.theme_mplay === "glass"

    Image {
        id: albumart_bg_blur
          anchors.fill: parent
          source: window.hasEmbeddedArt
            ? "image://art/" + window.artRevision
            : albumart.folderArt

          fillMode: Image.PreserveAspectCrop
          scale: 1.25
          opacity: 0.6
          visible: true
      }

    // might replace the way blur works tbh
    MultiEffect {
            id: blurPass1
            anchors.fill: parent
            source: albumart_bg_blur
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 64

            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: blurPass1
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 64
        }
        // dims the blurred background
        Rectangle {
                        anchors.fill: parent
                        color: "#000000"
                        opacity: 0.42
                    }

    }

    // Album art mask
    Rectangle {
        id: albumart_corners
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.bottomMargin: 7
        anchors.leftMargin: 12

        width: 95
        height: 95
        radius: 10
        visible: false

        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
        layer.textureSize: Qt.size(width * 2, height * 2)
    }

    // Album artwork
    Image {
        id: albumart

        property url folderArt: ""

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.bottomMargin: 7
        anchors.leftMargin: 12

        width: 95
        height: 95

        z: 2

        sourceSize.width: 200
        sourceSize.height: 200

        layer.enabled: true
        antialiasing: true
        layer.textureSize: Qt.size(width * 2, height * 2)

        fillMode: Image.PreserveAspectFit

        source: window.hasEmbeddedArt
                ? "image://art/" + window.artRevision
                : folderArt

        function updateArt() {
            if (albumart_model.status !== FolderListModel.Ready)
                return

            var preferred = [
                "cover", "folder", "front",
                "album", "albumart"
            ]

            var best = ""

            for (var i = 0; i < albumart_model.count; i++) {
                var base = albumart_model.get(i, "fileBaseName").toLowerCase()

                if (preferred.indexOf(base) !== -1) {
                    best = albumart_model.get(i, "fileUrl")
                    break
                }

                if (best === "")
                    best = albumart_model.get(i, "fileUrl")
            }

            folderArt = best
        }

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: albumart_corners
        }
    }

  // placeholder album artwork, taken from AlbumDisplay.qml
   /* Rectangle {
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
    */

    // Track title
    Label {
        id: trackname

        z: 2

        anchors.left: albumart.right
        anchors.bottom: albumart.bottom
        anchors.leftMargin: 16
        anchors.bottomMargin: 76

        color: window.textColour
        font.pixelSize: 16
        font.bold: true

        // to display the famous [e] thing in explicit songs
        text: {
            if (musplay.source.toString() === "")
                return qsTr("Select a song to start groovin'")
            let title = musplay.metaData.stringValue(MediaMetaData.Title)
            if (title === "") {
                 // fall back to the file name without its extension
                 let name = decodeURIComponent(musplay.source.toString())
                                .split("/").pop()          // last path segment
                                .replace(/\.[^.]+$/, "")   // strip extension
                 return name !== "" ? name : qsTr("A song with no name")
             }

            return title.replace("[Explicit]", "🅴")
        }

            }

    // Artist's name
    Label {
        id: artist_name

        property bool showAlbumArtist: false

        z: 2

        anchors.left: albumart.right
        anchors.bottom: albumart.bottom
        anchors.leftMargin: 16
        anchors.bottomMargin: 60

        color: window.textColour
        font.pixelSize: 14

        text: {
            if (musplay.source.toString() === "")
                return ""

            let artist = showAlbumArtist
                ? musplay.metaData.stringValue(MediaMetaData.AlbumArtist)
                : String(musplay.metaData.value(MediaMetaData.ContributingArtist))

            if (artist === "undefined")
                return qsTr("Unknown artist")

            let artists = artist.split(",")
                               .map(a => a.trim())
                               .filter(a => a !== "")

            return artists.length > 0
                ? artists.join(", ")
                : qsTr("Unknown artist")
        }

        // switch to album artist when the artist name is clicked,  vice versa
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                artist_name.showAlbumArtist = !artist_name.showAlbumArtist
            }
        }

        ToolTip.visible: false
    }

    // Name of the album
    Label {
        id: album_name

        z: 2

        anchors.left: albumart.right
        anchors.bottom: albumart.bottom
        anchors.leftMargin: 16
        anchors.bottomMargin: 45

        color: window.textColour
        font.pixelSize: 13

        text: {
            let album = (musplay.metaData && !musplay.metaData.isEmpty())
                   ? musplay.metaData.stringValue(MediaMetaData.AlbumTitle)
                   : ""
           if (musplay.playbackState === MediaPlayer.PlayingState || musplay.playbackState === MediaPlayer.PausedState) {
                return album !== "" ? album : qsTr("Unknown album")
            }
           return ""
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
}
    }


    // Album artwork colour sampler
    Canvas {
        id: sampler

        width: 16
        height: 15
        opacity: 0

        property url art: albumart.folderArt

        onArtChanged: {
            if (art.toString() !== "")
                loadImage(art)
            else if (!window.hasEmbeddedArt)
                window.artwork_colour = "#808080"
        }

        onImageLoaded: requestPaint()

        onPaint: {
            if (window.hasEmbeddedArt ||
                art.toString() === "" ||
                !isImageLoaded(art))
                return

            var ctx = getContext("2d")

            ctx.clearRect(0, 0, width, height)
            ctx.drawImage(art, 0, 0, width, height)

            var d = ctx.getImageData(0, 0, width, height).data

            var r = 0
            var g = 0
            var b = 0
            var n = width * height

            for (var i = 0; i < d.length; i += 4) {
                r += d[i]
                g += d[i + 1]
                b += d[i + 2]
            }

            window.artwork_colour = Qt.rgba(
                r / n / 255,
                g / n / 255,
                b / n / 255,
                1
            )
        }
    }

    // Playback buttons
    Row {
        id: playback_buttons

        spacing: 22

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 37
        anchors.rightMargin: 25

        z: 3

        Item {
            id: backqueue

            width: 28
            height: 28

            Image {
                id: backqueue_button

                anchors.fill: parent

                source:  "resources/backinline.svg"

                sourceSize: Qt.size(25, 25)
                fillMode: Image.PreserveAspectFit
                visible: false
            }

            MultiEffect {
                anchors.fill: parent

                source: backqueue_button

                brightness: 1.0
                colorization: 1.0
                colorizationColor: window.textColour
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                   window.playAt(window.queue_current - 1)
                }
            }
        }

        Item {
            id: playnpause

            width: 28
            height: 28

            Image {
                id: playnpause_icon

                anchors.fill: parent

                source: musplay.playbackState === MediaPlayer.PlayingState
                        ? "resources/pause.svg"
                        : "resources/play.svg"

                sourceSize: Qt.size(25, 25)
                fillMode: Image.PreserveAspectFit
                visible: false
            }

            MultiEffect {
                anchors.fill: parent

                source: playnpause_icon

                brightness: 1.0
                colorization: 1.0
                colorizationColor: window.textColour
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    if (musplay.playbackState === MediaPlayer.PlayingState)
                        musplay.pause()
                    else
                        musplay.play()
                }
            }
        }

        Item {
            id: frontqueue

            width: 28
            height: 28

            Image {
                id: frontqueue_button

                anchors.fill: parent

                source:  "resources/frontinline.svg"

                sourceSize: Qt.size(25, 25)
                fillMode: Image.PreserveAspectFit
                visible: false
            }

            MultiEffect {
                anchors.fill: parent

                source: frontqueue_button

                brightness: 1.0
                colorization: 1.0
                colorizationColor: window.textColour
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                   window.playAt(window.queue_current + 1)
                }
            }
        }


        Item {
            id: loop

            width: 28
            height: 28

            Image {
                id: loop_icon

                anchors.fill: parent

                source: musplay.loops === MediaPlayer.Infinite
                        ? "resources/queue_nonrepeat.svg"
                        : "resources/repeat.svg"

                sourceSize: Qt.size(25, 25)
                fillMode: Image.PreserveAspectFit
                visible: false
            }

            MultiEffect {
                anchors.fill: parent

                source: loop_icon

                brightness: 1.0
                colorization: 1.0
                colorizationColor: window.textColour
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    if (musplay.loops === MediaPlayer.Infinite) {
                        console.log("Unlooping")
                        musplay.loops = MediaPlayer.Once
                    } else {
                        console.log("Looping")
                        musplay.loops = MediaPlayer.Infinite
                    }
                }
            }
        }


        Item {
            id: shuffle

            width: 28
            height: 28

            // not sure why it works better when flipped, but here we are
            Image {
                id: shuffle_icon

                anchors.fill: parent

                source: window.shuffle === true
                        ? "resources/shuffleoff.svg"
                        : "resources/shuffle.svg"

                sourceSize: Qt.size(25, 25)
                fillMode: Image.PreserveAspectFit
                visible: false
            }

            MultiEffect {
                anchors.fill: parent

                source: shuffle_icon

                brightness: 1.0
                colorization: 1.0
                colorizationColor: window.textColour
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    window.shuffle = !window.shuffle
                    if (window.shuffle) {
                        console.log("Shuffling")
                    } else {
                        console.log("Unshuffling")
                    }
                }
            }
        }

    }

    // Duration slider
    Slider {
        id: duration_slider

        from: 0.0
        to: 1.0
        width: 210
        visible: musplay.playbackState === MediaPlayer.PlayingState
                 || musplay.playbackState === MediaPlayer.PausedState
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.bottomMargin: 38
        anchors.leftMargin: 124
        background: Rectangle {
            x: duration_slider.leftPadding
            y: duration_slider.topPadding + duration_slider.availableHeight / 2 - height / 2
            implicitWidth: 225
            implicitHeight: 7
            width: duration_slider.availableWidth
            height: implicitHeight
            radius: height / 2
            color: "#E0E0E0"

            Rectangle {
                width: 7 + duration_slider.visualPosition * (parent.width - 14)
                height: parent.height
                color: window.artwork_colour
                radius: height / 2
        }
            // Outline (copied colour changing text code from textColour to apply to both themese
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                border.width: 1
                border.color: artwork_colour.hslLightness > 0.72 ? "#232323" : "#D3D3D3"
            }


        }

        handle: Rectangle {
            x: duration_slider.leftPadding + duration_slider.visualPosition * (duration_slider.availableWidth - width)
            y: duration_slider.topPadding + duration_slider.availableHeight / 2 - height / 2
            implicitWidth: 14
            implicitHeight: 14
            radius: width / 2
            color: duration_slider.pressed ? Qt.darker(window.artwork_colour, 1.2) : window.artwork_colour
              border.width: 1
              border.color: artwork_colour.hslLightness > 0.72 ? "#232323" : "#D3D3D3"
        }

        z: 3

        enabled: musplay.seekable

        Binding {
            target: duration_slider
            property: "value"
            value: musplay.duration > 0 ? musplay.position / musplay.duration : 0
            when: !duration_slider.pressed
        }

        onMoved: {
            musplay.setPosition(value * musplay.duration)
            window.skip_count++
            if (!window.skip_count && window.skip_count > window.skip_count - 1) {
                console.log("Slider has been interacted with.")
            }
        }
    }


    // Playback time
    Label {
        id: playtime

        z: 2

        anchors.left: albumart.right
        anchors.bottom: albumart.bottom
        anchors.leftMargin: 16
        anchors.bottomMargin: 15

        color: window.textColour
        font.pixelSize: 12
        visible: musplay.playbackState === MediaPlayer.PlayingState
                     || musplay.playbackState === MediaPlayer.PausedState

        text: window.formatTime(musplay.position)
              + " / " + window.formatTime(musplay.duration)
    }

}

}
