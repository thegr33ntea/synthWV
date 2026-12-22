// PlaylistDisplay.qml - Shows a grid that displays the user's playlists.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: root

    property var playlists: []

    signal playlistSelected(var playlistData)

    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: 115
        anchors.leftMargin: 5
        anchors.rightMargin: 5
        spacing: 5

        Label {
            text: qsTr("Playlists")
            font.pixelSize: 20
            font.bold: true
            Layout.margins: 5
        }

        GridView {
            id: playlistGrid

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            readonly property int preferredCellWidth: 165
            readonly property int columns: Math.max(
                1, Math.floor(width / preferredCellWidth)
            )

            cellWidth: Math.floor(width / columns)
            cellHeight: cellWidth * 1.2

            model: root.playlists

            maximumFlickVelocity: 5500

            delegate: Item {
                width: playlistGrid.cellWidth
                height: playlistGrid.cellHeight

                Menu {
                    id: playlistContextMenu

                    MenuItem {
                        text: qsTr("Open playlist")
                        onTriggered: root.playlistSelected(modelData)
                    }

                    MenuItem {
                        text: qsTr("Add songs to playlist")
                        onTriggered: {
                            console.log("Add songs to:", modelData.name)
                        }
                    }

                    MenuItem {
                        text: qsTr("Rename playlist")
                        onTriggered: {
                            console.log("Rename:", modelData.name)
                        }
                    }

                    MenuItem {
                        text: qsTr("Delete playlist")
                        onTriggered: {
                            console.log("Delete:", modelData.name)
                        }
                    }
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse

                    onWheel: (event) => {
                        const step = event.angleDelta.y / 120 * 80

                        playlistGrid.contentY = Math.max(
                            playlistGrid.originY,
                            Math.min(
                                playlistGrid.contentY - step,
                                playlistGrid.originY
                                    + playlistGrid.contentHeight
                                    - playlistGrid.height
                            )
                        )
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 4

                    Rectangle {
                        id: playlistSquare

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.maximumHeight: 260
                        Layout.alignment: Qt.AlignHCenter

                        radius: 10
                        color: "#353535"
                        clip: true

                        Label {
                            anchors.centerIn: parent
                            text: "♫"
                            font.pixelSize: 64
                            color: "white"
                        }

                        TapHandler {
                            onTapped: {
                                root.playlistSelected(modelData)
                            }
                        }

                        TapHandler {
                            acceptedButtons: Qt.RightButton

                            onTapped: {
                                playlistContextMenu.popup()
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton
                            cursorShape: Qt.PointingHandCursor
                        }
                    }

                    Label {
                        Layout.fillWidth: true

                        text: modelData.name
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Label {
                        Layout.fillWidth: true

                        text: modelData.trackCount === 1
                              ? qsTr("1 song")
                              : qsTr("%1 songs").arg(modelData.trackCount)

                        color: "gray"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
