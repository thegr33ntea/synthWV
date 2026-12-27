// Preferences.qml - Here are the preferences, duh.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore

Item {
    id: preferencesPage

    property var devices
    property var output
    property url currentFolder: StandardPaths.writableLocation(StandardPaths.MusicLocation)
    property string songSort: "album"

    signal simpleSel()
    signal glassSel()
    // signal qtSel() // now scrapped, kept for compatibility purposes until resolved

    signal reverseChecked()
    property bool reverseSort: false
    signal reverseToggled(bool enabled)

    signal songSortChosen (string mode)
    signal folderRequested()

    ButtonGroup {
        id: style
        exclusive: true
    }

    ButtonGroup {
        id: sorting
        exclusive: true
    }


    // scroll bar, it is what it is.

    ScrollView {
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
    ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }


    ColumnLayout {
        anchors.fill: parent
        spacing: 4

        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.margins: 10

            text: qsTr("Preferences")
            font.pixelSize: 20
            font.bold: true
        }

        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.margins: 10

            text: qsTr("Change device")
            font.pixelSize: 15
            font.bold: true
        }

        ComboBox {
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 15
            Layout.preferredWidth: 300

            model: preferencesPage.devices.audioOutputs
            textRole: "description"
            onActivated: (index) => {
                   preferencesPage.output.device =
                       preferencesPage.devices.audioOutputs[index]
               }
        }

        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 10
            Layout.bottomMargin: 5

            text: qsTr("Change music player theme")

            font.pixelSize: 15
            font.bold: true
        }

        // Theme selection
        ColumnLayout {
            Layout.leftMargin: 10
            spacing: 4

            RadioButton {
                text: qsTr("Glass")
                ButtonGroup.group: style
                checked: synthwv_pref_settings.theme_mplay === "glass"

                onCheckedChanged: {
                    if (checked)
                        glassSel()
                }
            }

            RadioButton {
                text: qsTr("Simplicity")
                ButtonGroup.group: style
                checked: synthwv_pref_settings.theme_mplay === "simple"

                onCheckedChanged: {
                    if (checked)
                        simpleSel()
                }
            }
        }

        // Sorting selection
        RowLayout {
            Layout.leftMargin: 10
            spacing: 4
        ColumnLayout {
            // holds the mode

            Label {
                Layout.alignment: Qt.AlignLeft
                Layout.bottomMargin: 5
                text: qsTr("Sorting")
                font.pixelSize: 15
                font.bold: true
            }
            CheckBox {
                Layout.leftMargin: 5
                id: reverse_box
                text: qsTr("Reverse order")
                checked: preferencesPage.reverseSort
                onToggled: preferencesPage.reverseToggled(checked)

            }
            Repeater {
                model: [
                    { label: qsTr("Album"), mode: "album" },
                    { label: qsTr("Song name"),  mode: "title" },
                    { label: qsTr("Artist"),  mode: "artist" },
                    { label: qsTr("Runtime"),            mode: "duration" }
                ]


                delegate: RadioButton {
                    Layout.leftMargin: 5

                    required property var modelData
                    text: modelData.label
                    ButtonGroup.group: sorting
                    checked: preferencesPage.songSort === modelData.mode
                    onClicked: preferencesPage.songSortChosen(modelData.mode)
                }
            }
        }

        }


        ColumnLayout {
            spacing: 4
            Layout.leftMargin: 10

        Label {
            Layout.alignment: Qt.AlignLeft

            text: qsTr("Change folder")
            font.pixelSize: 15
            font.bold: true
            Layout.bottomMargin: 5
        }

        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.bottomMargin: 5

            text: qsTr("Current folder is set to: ") + decodeURIComponent(preferencesPage.currentFolder.toString().replace("file://", ""))
            font.pixelSize: 13
            font.bold: false
        }

        Button {
            text: qsTr("Select a folder")
            Layout.leftMargin: 5

            onClicked: {
                onClicked: preferencesPage.folderRequested()
            }
        }
    }

        Dialog {
            id: infodiag
            title: qsTr("About synthWV")
            anchors.centerIn: Overlay.overlay
               width: 460
               height: 285
               font.pixelSize: 14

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
                   text: qsTr("A jam-packed music player for ") + window.osName + qsTr(".")
               }
               Label {
                   id: ver
                   text: "(v1.0) Liverpool, Alpha 20261228"
                   font.bold: true
               }

               Label {
                   id: github_repo_link
                   textFormat: Text.StyledText
                   text: qsTr("Source code: <a href=\"https://github.com/thegr33ntea/synthWV\">GitHub</a>")
                   wrapMode: Text.WordWrap
                   onLinkActivated: (link) => Qt.openUrlExternally(link)

                   HoverHandler {
                       cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                   }
               }

               Label {
                   id: license_info
                   text: qsTr("<b>synthWV</b> is free software under the GNU GPL v3 or later.<br>It comes with no warranty whatsoever.")
                   wrapMode: Text.WordWrap
               }

               Label {
                   id: lucide_credit
                   text: qsTr("Icons used in the app have been taken from <b><a href=\"https://lucide.dev\">Lucide</a></b>.<br>Lucide's assets fall under the ISC License.")
                   wrapMode: Text.WordWrap
                   onLinkActivated: (link) => Qt.openUrlExternally(link)

                   HoverHandler {
                       cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                   }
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

        ColumnLayout {
            Layout.leftMargin: 10
            spacing: 4

        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.bottomMargin: 5

            text: qsTr("About synthWV")
            font.pixelSize: 15
            font.bold: true
        }

        Button {
            text: qsTr("Check version")
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 5

            onClicked: {
                onClicked: infodiag.open()
            }
        }
    }

        Item {
            Layout.fillHeight: true
            }
        }
    }
}
