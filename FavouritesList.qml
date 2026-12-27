import QtQuick
import QtQuick.Controls
import QtQuick.Layouts


Item {
    Component.onCompleted: {
        console.log("========== FAVOURITES ==========")

        console.log("Favourites list loaded")
        console.log("All tracks:", window.allTracks.length)
        console.log("Search results:", window.results.length)
        console.log("Database favourite URLs:", db.favouriteUrls())
        console.log("Favourite set:", JSON.stringify(window.favouriteSet))
        console.log("Favourite tracks:", window.favouriteTracks.length)

        for (let i = 0; i < window.favouriteTracks.length; ++i) {
            let track = window.favouriteTracks[i]

            console.log("Favourite:", track.title,
                        "| URL:", track.fileUrl.toString())
        }

        console.log("============================================")
    }
    id: root



    SystemPalette {
        id: sysPalette
        colorGroup: SystemPalette.Active
    }

    Rectangle {
        anchors.fill: parent
        color: palette.window
    }

    ColumnLayout {

        anchors.fill: parent
        spacing: 2
        anchors.leftMargin: 5
        anchors.rightMargin: 5
    Label {
        text: qsTr("Favourites")
        // color: sysPalette.windowText

        font.pixelSize: 20
        Layout.margins: 5
        font.bold: true
        wrapMode: Text.WordWrap

        /* anchors.fill: parent
        anchors.margins: 10
        */

    }

    ListView {
        id: favlist_view

        Layout.fillWidth: true
        Layout.fillHeight: true

        // scroll bar, it is what it is.

        ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

        Layout.topMargin: 2
        Layout.leftMargin: 5
        Layout.rightMargin: 5
        Layout.bottomMargin: 120
        clip: true
        spacing: 2


        // enables keyboard navigation
        keyNavigationEnabled: true
        focus: true

        /* Keys.onUpPressed: favlist_view.incrementCurrentIndex()
        Keys.onDownPressed: favlist_view.decrementCurrentIndex()
        */

        model: window.favouriteTracks

        // when no songs were favourited
        Label {
            id: no_fav_found
            anchors.centerIn: parent
            width: parent.width - 40
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter

            visible: favlist_view.count === 0

            text: "You haven't favourited anything yet!\nRight click on a song to add a tune you love."
            color: palette.windowText
            opacity: 0.65
        }

        // displays list of songs
        delegate: ItemDelegate {
            id: favRow
            required property var modelData
            required property int index

            width: favlist_view.width
            height: 48
            // font.pixelSize: 15

            leftPadding: 2
            rightPadding: 2
            topPadding: 0
            bottomPadding: 0

            highlighted: index === window.queue_current

            contentItem: RowLayout {
            id: favRow_display
            // anchors.fill: parent
            spacing: 13
            ColumnLayout {
                Layout.preferredWidth: Math.round(favlist_view.width * 0.38)
                Layout.maximumWidth: Math.round(favlist_view.width * 0.38)
                Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
                Layout.leftMargin: 10
                spacing: 0

            Label {
            id: songtitle
            Layout.fillWidth: true

            font.pixelSize: 13
            font.bold: true

            elide: Text.ElideRight
            text: (modelData.title || "???")

            }

            Label {
                id: artistname
                Layout.fillWidth: true
                font.pixelSize: 12
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignLeft
                text: (modelData.artist || "Unknown artist")

            }
            }

            Label {
                id: albumname

                Layout.preferredWidth: 45
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight

                font.bold: true
                font.pixelSize: 14
             text: (modelData.album || "Unknown album")

            }

            // the song's play count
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

            Label {
                id: durationinfo
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: 10
                font.pixelSize: 15
             text:  window.formatTime(modelData.duration || "???")

            }

            }

            background: Rectangle {
                radius: 8
                color: favRow.highlighted ? Qt.alpha(window.artwork_colour, 0.35)
                     : favRow.down        ? Qt.rgba(1, 1, 1, 0.12)
                     : favRow.hovered     ? Qt.rgba(1, 1, 1, 0.07)
                     :                       Qt.rgba(1, 1, 1, 0.03)

                Behavior on color { ColorAnimation { duration: 120 } }
            }
            onClicked: {
                if (modelData.fileUrl) {
                    musplay.source = modelData.fileUrl
                    window.playQueue(index, window.favouriteTracks)
                }
            }

            TapHandler {
                // show something if right click
                acceptedButtons: Qt.RightButton
                onTapped: contMenu.popup()
            }

            MouseArea {
                anchors.fill: favRow
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.NoButton

        }
        Menu {
            id: contMenu

            MenuItem {
                id: playlist_add
                text: qsTr("Add to a playlist")
                onTriggered: {
                console.log("Playlist")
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
                        const favSet = window.favouriteSet
                        return favSet[window.normaliseUrl(modelData.fileUrl)] === true
                    }

                    text: isFav
                          ? qsTr("Remove from favourites")
                          : qsTr("Add to favourites")

                    onTriggered: {
                        db.setFavourite(modelData.fileUrl, !isFav)
                    }
                }
                MenuItem {
                    id: edit_tag
                    text: qsTr("Edit tag")
                    onTriggered: {

                    console.log("Edit tag")
                    }
                }
                }

                }
    }
    }
        }


