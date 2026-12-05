/*
 *  Raksha OS Calamares Installation Slideshow
 *
 *  SPDX-FileCopyrightText: 2024-2026 Pasan Senanayake <prs.vid@gmail.com>
 *  SPDX-License-Identifier: GPL-2.0-or-later
 *
 *  Four slides highlighting key Raksha OS capabilities.
 */

import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    // Auto-advance every 12 seconds
    Timer {
        interval: 12000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    // ==================== Slide 1: AI-Powered OS ====================
    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0a0a14"

            Column {
                anchors.centerIn: parent
                spacing: 20
                width: parent.width * 0.85

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🧠"
                    font.pixelSize: 64
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "AI-Powered Operating System"
                    font { pixelSize: 22; bold: true }
                    color: "#00E5FF"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    text: "Raksha OS ships with <b>Google Gemma</b> and <b>NVIDIA Nemotron</b> " +
                          "language models running locally on your hardware.<br/><br/>" +
                          "No cloud dependency. No data leaving your machine. " +
                          "Your AI assistant lives right here, working offline and at full speed."
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 14
                    color: "#B0BEC5"
                    textFormat: Text.RichText
                }
            }
        }
    }

    // ==================== Slide 2: Multi-Distro ====================
    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0a0a14"

            Column {
                anchors.centerIn: parent
                spacing: 20
                width: parent.width * 0.85

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🪨"
                    font.pixelSize: 64
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Multi-Distro with Bedrock Linux"
                    font { pixelSize: 22; bold: true }
                    color: "#00E5FF"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    text: "Run packages from <b>multiple package ecosystems</b> " +
                          "on the same system, simultaneously.<br/><br/>" +
                          "Bedrock Linux strata let you mix and match the best tools from " +
                          "every distribution without containers or VMs."
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 14
                    color: "#B0BEC5"
                    textFormat: Text.RichText
                }
            }
        }
    }

    // ==================== Slide 3: Ash Cognitive Agent ====================
    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0a0a14"

            Column {
                anchors.centerIn: parent
                spacing: 20
                width: parent.width * 0.85

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "👁️"
                    font.pixelSize: 64
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Ash — Your Cognitive Agent"
                    font { pixelSize: 22; bold: true }
                    color: "#00E5FF"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    text: "Ash is the built-in AI agent that understands your workflow.<br/><br/>" +
                          "It monitors system state, automates repetitive tasks, " +
                          "manages packages across strata, and learns your preferences — " +
                          "all through natural language conversation."
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 14
                    color: "#B0BEC5"
                    textFormat: Text.RichText
                }
            }
        }
    }

    // ==================== Slide 4: Security ====================
    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0a0a14"

            Column {
                anchors.centerIn: parent
                spacing: 20
                width: parent.width * 0.85

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🛡️"
                    font.pixelSize: 64
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Defibrillator Security Watchdog"
                    font { pixelSize: 22; bold: true }
                    color: "#00E5FF"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    text: "The <b>Defibrillator</b> watchdog continuously monitors system integrity, " +
                          "detects anomalous behaviour, and can automatically recover from " +
                          "compromised states.<br/><br/>" +
                          "Defence-grade protection that watches your back " +
                          "so you can focus on what matters."
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 14
                    color: "#B0BEC5"
                    textFormat: Text.RichText
                }
            }
        }
    }
}
