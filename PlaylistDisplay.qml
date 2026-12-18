import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    ColumnLayout {
        anchors.fill: parent

        Label {
            text: qsTr("Playlist")
            Layout.margins: 10
            font.pixelSize: 20
            font.bold: true
            wrapMode: Text.WordWrap
        }

        Item { Layout.fillHeight: true }   // pushes the label to the top
    }

    Grid {
        id: playlistGrid

        columns: 3
        spacing: 30
        anchors.centerIn: parent

        Rectangle { color: "orange"; width: 150; height: 150 }
        Rectangle { color: "purple"; width: 150; height: 150 }
        Rectangle { color: "black";  width: 150; height: 150 }
        Rectangle { color: "brown";  width: 150; height: 150 }
    }
}