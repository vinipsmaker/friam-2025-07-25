import QtCore
import QtQuick
import QtQuick.Controls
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
        // Render the dialog in-scene (Popup.Item) instead of a separate
        // window (Popup.Window). The WM can re-map the separate dialog
        // window after the main window is resized, making the dialog
        // re-appear even though it was already accepted and closed.
        popupType: Popup.Item
    }
}
