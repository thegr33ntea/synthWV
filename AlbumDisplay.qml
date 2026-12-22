// AlbumDisplay - Shows a grid featuring the albums present in the current folder
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: root
    property var albums

    signal albumSelected(var albumData)

    ColumnLayout {
        anchors.fill: parent
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 115
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 5
        anchors.rightMargin: 5


        Label {
            text: qsTr("Albums")
            font.pixelSize: 20
            Layout.margins: 5
            font.bold: true
            wrapMode: Text.WordWrap
        }

        GridView {
            id: albumGrid

            Layout.fillWidth: true
            clip: true
            Layout.fillHeight: true
            readonly property int preferredCellWidth: 165
            readonly property int columns: Math.max(
                1,
                Math.floor(width / preferredCellWidth)
            )

            cellWidth: Math.floor(width / columns)
            cellHeight: cellWidth * 1.2


            model: root.albums


            // scroll speed
             maximumFlickVelocity: 5500

            delegate: Item {
                width: albumGrid.cellWidth
                height: albumGrid.cellHeight



                TapHandler {
                    // show something if right click
                    acceptedButtons: Qt.RightButton
                    onTapped: contMenu.popup()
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
                                  const tracks = modelData.tracks
                                  if (!tracks || tracks.length === 0)
                                      return false
                                  for (let i = 0; i < tracks.length; ++i) {
                                      if (favSet[window.normaliseUrl(tracks[i].fileUrl)] !== true)
                                          return false
                                  }
                                  return true
                              }
                            text: isFav
                                  ? qsTr("Remove album from favourites")
                                  : qsTr("Add album to favourites")

                            onTriggered: {
                                const target = !isFav
                                for (const t of modelData.tracks)
                                    db.setFavourite(t.fileUrl, target)
                            }
                        }
                        MenuItem {
                            id: edit_tag
                            text: qsTr("Delete album")
                            onTriggered: {

                            console.log("Delete album")
                            }
                        }
                        }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse

                    onWheel: (event) => {
                        const pixelsPerNotch = 80
                        const step = event.angleDelta.y / 120
                                     * pixelsPerNotch

                        albumGrid.contentY = Math.max(
                            albumGrid.originY,
                            Math.min(
                                albumGrid.contentY - step,
                                albumGrid.originY
                                + albumGrid.contentHeight
                                - albumGrid.height
                            )
                        )
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 4

                    // Album artwork
                    Rectangle {
                        id: album_square

                        Layout.preferredWidth: Math.min(parent.width * 0.94, 260)
                        Layout.preferredHeight: Layout.preferredWidth

                        Layout.maximumHeight: 300
                        Layout.maximumWidth: 300
                        Layout.alignment: Qt.AlignHCenter

                        layer.enabled: true
                        layer.smooth: true

                        radius: 10
                        clip: true
                        color: "#353535"
                               layer.effect: MultiEffect {
                                   maskEnabled: true
                                   maskSource: albumart_corners

                                   maskThresholdMin: 0.5
                                   maskSpreadAtMin: 1.0
                               }


                        Image {
                            id: album_art

                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop

                            asynchronous: true
                            cache: true
                            source: modelData.cover || ""
                        }

                        // adopted code from MusPlayerUI.qml for rounded corners
                        Rectangle {
                            id: albumart_corners

                            width: album_art.width
                            height: album_art.height
                            radius: 10
                            visible: false
                            color: "white"

                            layer.enabled: true
                            antialiasing: true
                            // layer.textureSize: Qt.size(width * 2, height * 2)
                        }


                        // Loading placeholder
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

                        // onClick
                        TapHandler {
                            id: album_clicked
                            onTapped: {
                                 root.albumSelected(modelData)
                                console.log(modelData.album + " album clicked.")
                            }
                        }

                        // enable mouse to interact with the album artwork
                        MouseArea {
                            anchors.fill: album_square
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.NoButton
                        }

                    }

                    // Album title
                    Label {
                        Layout.fillWidth: true

                        text: modelData.album
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    // Artist name
                    Label {
                        Layout.fillWidth: true

                        text: modelData.artist
                        color: "gray"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
