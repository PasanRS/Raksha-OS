/*
 *  Raksha OS SDDM Login Theme — Main.qml
 *
 *  SPDX-FileCopyrightText: 2024-2026 Pasan Senanayake <prs.vid@gmail.com>
 *  SPDX-License-Identifier: GPL-2.0-or-later
 *
 *  A self-contained SDDM greeter with glassmorphic login card,
 *  brand-coloured accents (cyan #00E5FF, red #FF1744), date/time
 *  widget, user avatar, and session/power controls.
 *
 *  This theme deliberately avoids Breeze component imports so it
 *  works on any Qt 6 + SDDM ≥ 0.20 installation without extra
 *  KDE runtime dependencies.
 */

import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15
import Qt5Compat.GraphicalEffects
import SddmComponents 2.0

Rectangle {
    id: root

    width: 1920
    height: 1080
    color: "#0a0a14"

    // ----- Brand palette -----
    readonly property color brandCyan:    "#00E5FF"
    readonly property color brandRed:     "#FF1744"
    readonly property color cardBg:       Qt.rgba(0.06, 0.06, 0.10, 0.65)
    readonly property color cardBorder:   Qt.rgba(0, 0.90, 1.0, 0.18)
    readonly property color inputBg:      Qt.rgba(1, 1, 1, 0.06)
    readonly property color inputBorder:  Qt.rgba(1, 1, 1, 0.12)
    readonly property color textPrimary:  "#FFFFFF"
    readonly property color textSecondary:"#90A4AE"

    property string notificationText: ""

    TextConstants { id: textConstants }

    // ========================= Background =========================
    Image {
        id: bgImage
        anchors.fill: parent
        source: "background.svg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: true
    }

    // Subtle darkening overlay so the card stands out
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.30)
    }

    // ========================= Clock / Date =======================
    Column {
        id: clockColumn
        anchors {
            top: parent.top
            topMargin: 48
            horizontalCenter: parent.horizontalCenter
        }
        spacing: 4

        Text {
            id: timeLabel
            anchors.horizontalCenter: parent.horizontalCenter
            font { family: "DejaVu Sans"; pixelSize: 64; weight: Font.Light }
            color: root.textPrimary
            text: Qt.formatTime(new Date(), "HH:mm")
        }

        Text {
            id: dateLabel
            anchors.horizontalCenter: parent.horizontalCenter
            font { family: "DejaVu Sans"; pixelSize: 18 }
            color: root.textSecondary
            text: Qt.formatDate(new Date(), "dddd, MMMM d, yyyy")
        }

        Timer {
            interval: 30000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                var now = new Date()
                timeLabel.text = Qt.formatTime(now, "HH:mm")
                dateLabel.text = Qt.formatDate(now, "dddd, MMMM d, yyyy")
            }
        }
    }

    // ========================= Glassmorphic Login Card ============
    Item {
        id: cardContainer
        anchors.centerIn: parent
        width: 420
        height: cardLayout.implicitHeight + 80

        // Blur source behind card (glassmorphism)
        FastBlur {
            id: cardBlur
            anchors.fill: parent
            source: ShaderEffectSource {
                sourceItem: bgImage
                sourceRect: Qt.rect(cardContainer.x, cardContainer.y,
                                     cardContainer.width, cardContainer.height)
                live: true
            }
            radius: 48
            visible: false  // painted through the mask
        }

        // Card background with rounded corners
        Rectangle {
            id: cardMask
            anchors.fill: parent
            radius: 20
            color: root.cardBg
            border.color: root.cardBorder
            border.width: 1
            layer.enabled: true
            layer.effect: FastBlur {
                source: cardBlur
                radius: 48
            }
        }

        // Fallback: simple semi-transparent card if blur not available
        Rectangle {
            anchors.fill: parent
            radius: 20
            color: root.cardBg
            border.color: root.cardBorder
            border.width: 1
        }

        // Top accent line
        Rectangle {
            width: parent.width * 0.5
            height: 3
            radius: 2
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.3; color: root.brandCyan }
                GradientStop { position: 0.7; color: root.brandCyan }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            id: cardLayout
            anchors {
                fill: parent
                margins: 40
            }
            spacing: 16

            // ---- Logo ----
            Image {
                id: logo
                Layout.alignment: Qt.AlignHCenter
                source: "logo.svg"
                sourceSize.height: 200
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            // ---- User Avatar ----
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 80
                Layout.preferredHeight: 80

                Rectangle {
                    id: avatarFrame
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.color: root.brandCyan
                    border.width: 2

                    Image {
                        id: avatarImage
                        anchors.fill: parent
                        anchors.margins: 2
                        source: userModel.lastUser ? "faces/" + userModel.lastUser + ".face.icon" : ""
                        fillMode: Image.PreserveAspectCrop
                        visible: status === Image.Ready
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: avatarImage.width
                                height: avatarImage.height
                                radius: width / 2
                            }
                        }
                    }

                    // Fallback user icon (first letter of username)
                    Text {
                        anchors.centerIn: parent
                        visible: avatarImage.status !== Image.Ready
                        text: userModel.lastUser ? userModel.lastUser.charAt(0).toUpperCase() : "?"
                        font { pixelSize: 32; weight: Font.Medium }
                        color: root.brandCyan
                    }
                }
            }

            // ---- Username field ----
            TextField {
                id: usernameField
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                placeholderText: qsTr("Username")
                text: userModel.lastUser || ""
                font { family: "DejaVu Sans"; pixelSize: 14 }
                color: root.textPrimary
                placeholderTextColor: root.textSecondary
                horizontalAlignment: Text.AlignHCenter
                selectByMouse: true

                background: Item {
                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: root.inputBg
                        border.color: usernameField.activeFocus ? root.brandCyan : root.inputBorder
                        border.width: usernameField.activeFocus ? 2 : 1
                    }
                }

                Keys.onReturnPressed: passwordField.forceActiveFocus()
                Keys.onTabPressed: passwordField.forceActiveFocus()
            }

            // ---- Password field ----
            TextField {
                id: passwordField
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                placeholderText: qsTr("Password")
                echoMode: TextInput.Password
                font { family: "DejaVu Sans"; pixelSize: 14 }
                color: root.textPrimary
                placeholderTextColor: root.textSecondary
                horizontalAlignment: Text.AlignHCenter
                selectByMouse: true
                focus: true

                background: Rectangle {
                    radius: 10
                    color: root.inputBg
                    border.color: passwordField.activeFocus ? root.brandCyan : root.inputBorder
                    border.width: passwordField.activeFocus ? 2 : 1
                    Behavior on border.color { ColorAnimation { duration: 200 } }
                }

                Keys.onReturnPressed: loginButton.clicked()
            }

            // ---- Notification / error ----
            Text {
                id: notificationLabel
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? implicitHeight : 0
                visible: root.notificationText !== ""
                text: root.notificationText
                color: root.brandRed
                font { family: "DejaVu Sans"; pixelSize: 12 }
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            // ---- Login button ----
            Button {
                id: loginButton
                Layout.fillWidth: true
                Layout.preferredHeight: 44

                contentItem: Text {
                    text: qsTr("Log In")
                    font { family: "DejaVu Sans"; pixelSize: 15; weight: Font.DemiBold }
                    color: "#0a0a14"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Item {
                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: loginButton.pressed ? Qt.darker(root.brandCyan, 1.2) :
                               loginButton.hovered ? Qt.lighter(root.brandCyan, 1.1) :
                                                     root.brandCyan
                    }
                }

                onClicked: {
                    root.notificationText = ""
                    sddm.login(usernameField.text, passwordField.text, sessionSelect.currentIndex)
                }
            }

            // ---- Session selector ----
            ComboBox {
                id: sessionSelect
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                model: sessionModel
                currentIndex: sessionModel.lastIndex
                textRole: "name"
                font { family: "DejaVu Sans"; pixelSize: 13 }

                background: Rectangle {
                    radius: 8
                    color: root.inputBg
                    border.color: root.inputBorder
                    border.width: 1
                }
                contentItem: Text {
                    text: sessionSelect.displayText
                    color: root.textSecondary
                    font: sessionSelect.font
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    leftPadding: 12
                }
            }
        }
    }

    // ========================= Power Buttons (bottom-right) =======
    Row {
        anchors {
            bottom: parent.bottom
            right: parent.right
            margins: 24
        }
        spacing: 16

        ImageButton {
            id: btnSuspend
            source: "faces/.face.icon"
            visible: sddm.canSuspend
            onClicked: sddm.suspend()

            // Fallback: text button if image missing
            Text {
                anchors.centerIn: parent
                text: "⏾"
                font.pixelSize: 22
                color: root.textSecondary
            }
        }

        Button {
            width: 36; height: 36
            visible: sddm.canReboot
            contentItem: Text { text: "⟳"; font.pixelSize: 20; color: root.textSecondary; anchors.centerIn: parent }
            background: Rectangle { radius: 18; color: root.inputBg; border.color: root.inputBorder }
            onClicked: sddm.reboot()
            ToolTip.visible: hovered; ToolTip.text: qsTr("Restart")
        }

        Button {
            width: 36; height: 36
            visible: sddm.canPowerOff
            contentItem: Text { text: "⏻"; font.pixelSize: 20; color: root.brandRed; anchors.centerIn: parent }
            background: Rectangle { radius: 18; color: root.inputBg; border.color: root.inputBorder }
            onClicked: sddm.powerOff()
            ToolTip.visible: hovered; ToolTip.text: qsTr("Shut Down")
        }
    }

    // ========================= SDDM Signal Handlers ==============
    Connections {
        target: sddm
        function onLoginFailed() {
            root.notificationText = qsTr("Login failed. Please try again.")
            passwordField.text = ""
            passwordField.forceActiveFocus()
        }
        function onLoginSucceeded() {
            root.notificationText = ""
        }
    }

    // Give password field focus on load
    Component.onCompleted: {
        if (usernameField.text !== "")
            passwordField.forceActiveFocus()
        else
            usernameField.forceActiveFocus()
    }
}
