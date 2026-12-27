import QtQuick
import QtQuick.Controls
import QtQuick.Layouts


Item {
    Component.onCompleted: {
        console.log("SongList loaded")
        console.log("Songs in results:", window.results.length)
    }
    id: root

    // passes track
    signal contShow(var track)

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
        text: qsTr("Songs")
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
        id: musiclist_view

        Layout.fillWidth: true
        Layout.fillHeight: true

        // scroll bar, it is what it is.

        ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

        Layout.topMargin: 2
        Layout.leftMargin: 5
        Layout.rightMargin: 5
        anchors.bottomMargin: 115
        clip: true
        spacing: 5


        // enables keyboard navigation
        keyNavigationEnabled: true
        focus: true

        /* Keys.onUpPressed: musiclist_view.incrementCurrentIndex()
        Keys.onDownPressed: musiclist_view.decrementCurrentIndex()
        */

        model: window.results


        // when no songs were found
        Label {
            id: no_songs_found
            anchors.centerIn: parent
            width: parent.width - 40

            visible: musiclist_view.count === 0

            text: "Hmm... I don't think you have any tunes to groove to."
            color: palette.windowText
            opacity: 0.65
        }

        // displays list of songs
        delegate: ItemDelegate {
            id: songRow
            required property var modelData
            required property int index

            width: musiclist_view.width
            height: 44
            // font.pixelSize: 15

            leftPadding: 2
            rightPadding: 2
            topPadding: 1
            bottomPadding: 1

            highlighted: index === window.queue_current

            contentItem: RowLayout {
            id: songlistdisplay
            // anchors.fill: parent
            spacing: 13
            ColumnLayout {
                Layout.preferredWidth: Math.round(musiclist_view.width * 0.38)
                Layout.maximumWidth: Math.round(musiclist_view.width * 0.38)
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
                color: songRow.highlighted ? Qt.alpha(window.artwork_colour, 0.35)
                     : songRow.down        ? Qt.rgba(1, 1, 1, 0.12)
                     : songRow.hovered     ? Qt.rgba(1, 1, 1, 0.07)
                     :                       Qt.rgba(1, 1, 1, 0.03)

                Behavior on color { ColorAnimation { duration: 120 } }
            }
            onClicked: {
                if (modelData.fileUrl) {
                    musplay.source = modelData.fileUrl
                    window.playQueue(index)
                }
            }

            TapHandler {
                // show something if right click
                acceptedButtons: Qt.RightButton
                onTapped: {
                        root.contShow(songRow.modelData)
                    }
            }

            MouseArea {
                anchors.fill: songRow
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.NoButton

        }
        /*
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
                text: qsTr("Show original location")
                onTriggered: {
                const fileUrl = modelData.tracks[i].fileUrl
                db.openFileLocation(fileUrl)
                console.log("Show original location")
                }
            }
            } */

                }
    }
    }
        }


