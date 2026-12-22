// qstrs shall have languages soon
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore



Rectangle {
    id: welcomeRoot
    z: 1
    signal finished()
    signal simpleSel()
    signal glassSel()
    signal qtSel()
    signal folderRequested()

    // copy folderdial over for file selection
    FolderDialog {
         id: folderdial
         currentFolder: StandardPaths.writableLocation(StandardPaths.MusicLocation)
         title: qsTr("Select music folder")
         onAccepted: folderdial.open()
     }

    signal open();

    SystemPalette {
        id: sysPalette
    }

    color: sysPalette.window

    property int currentPage: 0
    property string selectedStyle: "Glass"

    ButtonGroup {
        id: styleGroup
        exclusive: true
    }

    // First page
    Item {
        id: firstpage
        anchors.fill: parent
        visible: welcomeRoot.currentPage === 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 15
            spacing: 10

            Label {
                text: qsTr("Welcome!")
                color: sysPalette.windowText
                font.pixelSize: 21
                font.bold: true
            }

            Label {
                text: qsTr("Thanks for installing synthWV, a rather jam packed music player for " + window.osName + ".\nThe setup won't take a few minutes.")
                color: sysPalette.windowText
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // FOR TESTING ONLY
            Button {
                id: skip
                text: "SKIP WELCOME"
                hoverEnabled: true
                ToolTip.visible: hovered
                ToolTip.text: qsTr("FOR DEBUGGING ONLY")
                onClicked: { welcomeRoot.finished(); }

        }
            Item { Layout.fillHeight: true }
        }
    }

    // Second page
    Item {
        id: helloEverybody
        anchors.fill: parent
        visible: welcomeRoot.currentPage === 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            Label {
                text: qsTr("What's your style?")
                color: sysPalette.windowText
                font.pixelSize: 21
                font.bold: true
            }

            Label {
                text: qsTr("Pick a style that fits your vibe.")
                color: sysPalette.windowText
                font.pixelSize: 14
            }

            // ROW featuring the radio buttons and it's descriptions
            GridLayout {
            Layout.alignment: Qt.AlignVCenter
            columns: 2
            columnSpacing: 13
            rowSpacing: 3
            RadioButton {
                id: glass
                text: qsTr("Glass")
                checked: true
                ButtonGroup.group: styleGroup

                onCheckedChanged: {
                    if (checked) {
                        welcomeRoot.selectedStyle = "Glass"
                        glassSel()
                        console.log("Glass")
                    }
                }
            }

            RadioButton {
                id: skeuomorphic
                text: qsTr("Simplicity")
                ButtonGroup.group: styleGroup

                onCheckedChanged: {
                    if (checked) {
                        welcomeRoot.selectedStyle = "Skeuomorphic"
                        simpleSel()
                        console.log("Skeuomorphic")
                    }
                }
            }
/* no longer used, but it will still be kept here as a template
  incase i forget something.
            RadioButton {
                id: qt_classic
                text: "Vanilla"
                checked: true
                ButtonGroup.group: styleGroup

                onCheckedChanged: {
                    if (checked) {
                        welcomeRoot.selectedStyle = "Vanilla"
                        console.log("Vanilla")
                    }
                }
            } */

    // Labels that explain the layout
    Label {
        id: glass_desc
        text: qsTr("Let the artwork be the music player.")
        color: sysPalette.windowText
        font.pixelSize: 13
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    Label {
        id: simple_desc
        text: qsTr("Simple and flat, as life should be. The gradient reflects the colour of the artwork.")
        color: sysPalette.windowText
        font.pixelSize: 13
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    /* Label {
        id: qt_classic_desc
        text: qsTr("Insert user's Qt theme here.")
        color: sysPalette.windowText
        font.pixelSize: 12
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    } */
}

    Item { Layout.fillHeight: true }
        }
    }

    Item { Layout.fillHeight: true }
    // Third page
    Item {
        id: wad_music
        anchors.fill: parent
        visible: welcomeRoot.currentPage === 2

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            Label {
                text: "Select other music folder"
                color: sysPalette.windowText
                font.pixelSize: 21
                font.bold: true
            }

            Label {
                text: qsTr("synthWV has already selected the Music folder.\nBut if that's not what you like then feel free to change it to something else.\n")
                color: sysPalette.windowText
                font.pixelSize: 14
            }

            Button {
                text: qsTr("Select a folder")

                onClicked: {
                    onClicked: welcomeRoot.folderRequested()
                }
    }
            Item { Layout.fillHeight: true }
}
    }
    // Fourth page
    Item {
        id: thankyou
        anchors.fill: parent
        visible: welcomeRoot.currentPage === 3

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            Label {
                text: qsTr("...and that's all we need")
                color: sysPalette.windowText
                font.pixelSize: 21
                font.bold: true
            }

            Label {
                text: qsTr("synthWV has now been set up. Proceed forth and listen to the tunes you love.\nGroove on!")
                color: sysPalette.windowText
                font.pixelSize: 14
            }

            Item { Layout.fillHeight: true }
    }
}
    // Navigation
    RowLayout {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 10
        spacing: 10

        Button {
            text: qsTr("Back")
            visible: welcomeRoot.currentPage === 1 || welcomeRoot.currentPage === 2 || welcomeRoot.currentPage === 3

            onClicked: {
                if (welcomeRoot.currentPage === 1) {
                    welcomeRoot.currentPage = 0
                } else if (welcomeRoot.currentPage === 2) {
                    welcomeRoot.currentPage = 1
                } else if (welcomeRoot.currentPage === 3) {
                    welcomeRoot.currentPage = 2
                }
            }
        }

        // next or finish
        Button {
            text: welcomeRoot.currentPage === 0 || welcomeRoot.currentPage === 1 || welcomeRoot.currentPage === 2  ? "Next" : "Finish"

            onClicked: {
                if (welcomeRoot.currentPage === 0) {
                    welcomeRoot.currentPage = 1
                } else if (welcomeRoot.currentPage === 1) {
                    welcomeRoot.currentPage = 2
                } else if (welcomeRoot.currentPage === 2) {
                    welcomeRoot.currentPage = 3
                }  else {
                    welcomeRoot.finished();
                }
            }
        }
    }
}

