import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QtQuick.Effects


Item {
    id: root


    Rectangle {
        anchors.fill: parent
        // color: "#262626"



    }
    ColumnLayout {
        anchors.fill: parent
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 115
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
    Label {
        text: qsTr("Favourites")
        // color: sysPalette.windowText

        font.pixelSize: 20
        Layout.margins: 8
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

        Layout.topMargin: 2
        clip: true
        spacing: 2


        // enables keyboard navigation
        keyNavigationEnabled: true
        focus: true

        /* Keys.onUpPressed: musiclist_view.incrementCurrentIndex()
        Keys.onDownPressed: musiclist_view.decrementCurrentIndex()
        */

        model: window.results

        // scroll bar, it is what it is.
        ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

        delegate: ItemDelegate {
            required property var modelData
            required property int index

            width: musiclist_view.width
            height: 35


            highlighted: index === window.queue_current

            text: (modelData.folderName ?? "")
                  + " - "
                  + (modelData.fileBaseName ?? "")

            onClicked: {
                if (modelData.fileUrl) {
                    musplay.source = modelData.fileUrl
                    window.playQueue(index)
                }
            }

            TapHandler {
                // show something if right click
                acceptedButtons: Qt.RightButton
                onTapped: contMenu.popup()
            }
        }
        // when no songs were found
        Label {
            anchors.centerIn: parent

            visible: musiclist_view.count === 0

            text: "No songs found"
            color: "white"
        }
    Menu {
        id: contMenu
        MenuItem {
            id: play
            text: qsTr("Play")
            onTriggered: {
            if (modelData.fileUrl) {
            musplay.source = modelData.fileUrl
            window.playQueue(index)
        }
            }
            }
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
                text: qsTr("Add to favourites")
                onTriggered: {
                console.log("Favourite")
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


