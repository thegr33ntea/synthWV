// pragma Singleton

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore

Item {
    id: preferencesPage

    property var devices
    property var output
    property url currentFolder: StandardPaths.writableLocation(StandardPaths.MusicLocation)
    property string osName: (Qt.platform.os.charAt(0).toUpperCase() + Qt.platform.os.slice(1))

    signal simpleSel()
    signal glassSel()
    signal qtSel()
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
            font.pixelSize: 18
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
            Layout.leftMargin: 10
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
            Layout.margins: 10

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
        ColumnLayout {
            Layout.leftMargin: 10
            spacing: 4

            Label {
                Layout.alignment: Qt.AlignLeft
                Layout.margins: 10

                text: qsTr("Sorting")
                font.pixelSize: 15
                font.bold: true
            }

            RadioButton {
                text: qsTr("Song name (A - Z)")
                ButtonGroup.group: sorting
                checked: true

                onCheckedChanged: {
                    if (checked)
                        console.log("Forwards alphabet track")
                }
            }

            RadioButton {
                text: qsTr("Song name (Z - A)")
                ButtonGroup.group: sorting

                onCheckedChanged: {
                    if (checked)
                        console.log("Backwards alphabet track")
                }
            }

            RadioButton {
                text: qsTr("Album name (A - Z)")
                ButtonGroup.group: sorting

                onCheckedChanged: {
                    if (checked)
                        console.log("Forwards album")
                }
            }

            RadioButton {
                text: qsTr("Album (Z - A)")
                ButtonGroup.group: sorting

                onCheckedChanged: {
                    if (checked)
                        console.log("Backwards album")
                }
            }

            RadioButton {
                text: qsTr("Track number")
                ButtonGroup.group: sorting

                onCheckedChanged: {
                    if (checked)
                        console.log("Track number")
                }
            }

            RadioButton {
                text: qsTr("Runtime")
                ButtonGroup.group: sorting

                onCheckedChanged: {
                    if (checked)
                        console.log("RUNTIME")
                }
            }
        }


        ColumnLayout {
            Layout.leftMargin: 10
            spacing: 4

        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 10

            text: qsTr("Change folder")
            font.pixelSize: 15
            font.bold: true
        }



        Label {
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 10
            Layout.topMargin: 3

            text: qsTr("Current folder is set to: ") + currentFolder
            font.pixelSize: 13
            font.bold: false
        }

        Button {
            text: qsTr("Select a folder")
            Layout.leftMargin: 10

            onClicked: {
                onClicked: preferencesPage.folderRequested()
            }


        }

        }


        Dialog {
            id: infodiag
            title: qsTr("About synthWV")
            anchors.centerIn: Overlay.overlay
               width: 425
               height: 225
               font.pixelSize: 13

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
                   text: qsTr("A jam-packed music player for ") + osName + qsTr(".")
               }
               Label {
                   id: ver
                   text: "(v1.0) Liverpool, Alpha 20261212"
               }

               Label {
                   id: achtung_proto
                   text: qsTr("As with every alphas, nearly everything here may be VERY rough.\nBut hey, I am sure things will be better in the final version!")
                   wrapMode: Text.WordWrap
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
            Layout.leftMargin: 10

            text: qsTr("About synthWV")
            font.pixelSize: 15
            font.bold: true
        }

        Button {
            text: qsTr("Check version")
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 10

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
