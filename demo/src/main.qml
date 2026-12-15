import QtCore
import QtQuick
import QtQuick.Controls

Window {
    id: window
    width: 850; height: 640

    Rectangle {
        id: page
        anchors.fill: parent
        color: "lightgray"

        TextArea {
            id: textArea
	    placeholderText: "Enter encrypted text"
	    font.pointSize: 20
            textFormat: Qt.PlainText
            wrapMode: TextArea.Wrap
            focus: true
            selectByMouse: true
            persistentSelection: true
        }

        Button {
	    id: button
	    font.pointSize: 35
            text: "Decrypt"
            anchors.bottom: page.bottom
        }

        Button {
	    id: button2
	    font.pointSize: 35
            text: "simple plugin"
            anchors.bottom: page.bottom
            anchors.left: button.right
        }

        Button {
	    id: button3
	    font.pointSize: 35
            text: "Button 3"
            anchors.bottom: page.bottom
            anchors.left: button2.right
        }
    }
}
