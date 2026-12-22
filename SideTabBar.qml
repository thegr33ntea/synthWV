// SideTabBar.qml - The sidebar, used to navigate through the application.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Rectangle {
    id: root
    // for onclicks
    signal albumClick()
    signal songsClick()
    signal artistClick()
    signal genreClick()
    signal favClick()
    signal prefCall()

    signal plLstClick()
    signal favouriteclick()
    signal minimise()

    // Use the KDE theme

    // dark mode detection
    readonly property bool isDark:
        sysPalette.window.hsvValue < 0.5


    // dark mode detection - to add contrast between the window and the rest of the whatever
    readonly property bool isDark_flipped:
        sysPalette.window.hsvValue > 0.5

    Rectangle {
        anchors.fill: parent
        color: isDark_flipped ? "#000000" : "#FFFFFF"
        opacity: 0.10
    }

    width: 45
    anchors.top: parent.top
    anchors.bottom: parent.bottom

    SystemPalette {
               id: sysPalette
               colorGroup: SystemPalette.Active
           }

    color: sysPalette.window



    ColumnLayout {
        anchors.left: parent.left
        anchors.leftMargin: 7
        spacing: 20
        anchors.top: parent.top
        anchors.topMargin: 20

        Item {

            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
        Image {
        id: album_icon
        source: "resources/album.svg"

        anchors.centerIn: parent

        sourceSize: Qt.size(26, 26)
        visible: false

        }

        MultiEffect {
            source: album_icon
            width: 26
            height: 26
            anchors.centerIn: parent
            brightness: isDark ? 1.0 : 0.0
            colorization: 1.0
            colorizationColor: "#FFFFFF"
        }

        MouseArea {
            anchors.fill: parent

            ToolTip.visible: containsMouse
            ToolTip.text: qsTr("Album")
            ToolTip.delay: 500

               cursorShape: Qt.PointingHandCursor
               onClicked: {
                   root.albumClick()
               }
           }

        }

        Item {

            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
        Image {
        id: song_icon
        source: "resources/music.svg"
        anchors.centerIn: parent
        sourceSize: Qt.size(26, 26)
        visible: false

        }

        MultiEffect {
            source: song_icon
            width: 26
            height: 26
            anchors.centerIn: parent
            brightness: isDark ? 1.0 : 0.0
            colorization: 1.0
            colorizationColor: "#FFFFFF"
        }

        MouseArea {
               anchors.fill: parent
               cursorShape: Qt.PointingHandCursor
               onClicked: {
                   root.songsClick()
               }

               ToolTip.visible: containsMouse
               ToolTip.text: qsTr("Songs")
               ToolTip.delay: 500

           }

        }

        Item {

            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
        Image {
        id: plist_icon
        source: "resources/cassette-tape.svg"
        anchors.centerIn: parent
        sourceSize: Qt.size(26, 26)
        visible: false

        }

        MultiEffect {
            source: plist_icon
            width: 26
            height: 26
            anchors.centerIn: parent
            brightness: isDark ? 1.0 : 0.0
            colorization: 1.0
            colorizationColor: "#FFFFFF"
        }

        MouseArea {
            anchors.fill: parent
               cursorShape: Qt.PointingHandCursor

               onClicked: {
                   root.plLstClick()
               }

               ToolTip.visible: containsMouse
               ToolTip.text: qsTr("Playlists")
               ToolTip.delay: 500

           }

        }
        Item {

            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
        Image {
        id: fav_icon
        source: "resources/favourite.svg"
        anchors.centerIn: parent
        sourceSize: Qt.size(26, 26)
        visible: false

        }

        MultiEffect {
            source: fav_icon
            width: 26
            height: 26
            anchors.centerIn: parent
            brightness: isDark ? 1.0 : 0.0
            colorization: 1.0
            colorizationColor: "#FFFFFF"
        }

        MouseArea {
            anchors.fill: parent
               cursorShape: Qt.PointingHandCursor

               onClicked: {
                   root.favClick()
               }

               ToolTip.visible: containsMouse
               ToolTip.text: qsTr("Favourites")
               ToolTip.delay: 500

        }

        }

        Item {

        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
    Image {
    id: search_icon
    source: "resources/search.svg"
    anchors.centerIn: parent
    sourceSize: Qt.size(26, 26)
    visible: false

    }

    MultiEffect {
        source: search_icon
        width: 26
        height: 26
        anchors.centerIn: parent
        brightness: isDark ? 1.0 : 0.0
        colorization: 1.0
        colorizationColor: "#FFFFFF"
    }

    MouseArea {
        anchors.fill: parent
           cursorShape: Qt.PointingHandCursor
           onClicked: {
               if (mainTab.currentIndex !== 5) {
               if (search_bar.visible) {
                   search_bar.focus = false
                   search_bar.visible = false
               } else {
                   search_bar.visible = true
                   search_bar.forceActiveFocus()
               }
           }
           }

           ToolTip.visible: containsMouse
           ToolTip.text: qsTr("Search")
           ToolTip.delay: 500

       }

    }


        // << should minimise the prefcall, but for now it opens the preferences
        Item {

        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
    Image {
    id: pref_icon
    source: "resources/settings.svg"
    anchors.centerIn: parent
    sourceSize: Qt.size(26, 26)
    visible: false

    }

    MultiEffect {
        source: pref_icon
        width: 26
        height: 26
        anchors.centerIn: parent
        brightness: isDark ? 1.0 : 0.0
        colorization: 1.0
        colorizationColor: "#FFFFFF"
    }

    MouseArea {
        anchors.fill: parent
           cursorShape: Qt.PointingHandCursor
           onClicked: {
               root.prefCall()
           }

           ToolTip.visible: containsMouse
           ToolTip.text: qsTr("Preferences")
           ToolTip.delay: 500

       }

    }

        Item { Layout.fillHeight: true }
    }

    Item { Layout.fillHeight: true }
}