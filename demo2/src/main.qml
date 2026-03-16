import QtCore
import QtQuick
import QtQuick.Dialogs
import Emilua as Emilua

Window {
    id: window
    width: 800; height: 600

    Emilua.Image {
        id: img
	anchors.fill: parent
    }

    FileDialog {
        id: fileDialog
        currentFolder: StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0]
    }
}
