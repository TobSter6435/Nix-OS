import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts

ShellRoot {
    PanelWindow {
        id: bar
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: 38
        color: "transparent"

        property var workspaces: []
        property int cpuPct: 0
        property int catFrame: 0
        property string ramText: "--"
        property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
        property string dateText: Qt.formatDateTime(new Date(), "ddd, dd.MM.yyyy")

        Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: {
                var now = new Date();
                bar.clockText = Qt.formatDateTime(now, "HH:mm");
                bar.dateText = Qt.formatDateTime(now, "ddd, dd.MM.yyyy");
            }
        }

        Timer {
            interval: Math.max(45, Math.round(240 - bar.cpuPct * 1.95))
            running: true
            repeat: true
            onTriggered: {
                bar.catFrame = (bar.catFrame + 1) % 5;
                catCanvas.requestPaint();
            }
        }

        Process {
            id: wsProc
            command: ["niri", "msg", "-j", "workspaces"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        var list = JSON.parse(this.text);
                        list.sort(function(a, b) { return a.idx - b.idx; });
                        bar.workspaces = list;
                    } catch (e) {}
                }
            }
        }
        Timer {
            interval: 250
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: wsProc.running = true
        }

        Process {
            id: cpuProc
            command: ["python3", "-c", "import time; r=lambda:[int(x) for x in open(\"/proc/stat\").readline().split()[1:5]]; a=r(); time.sleep(0.3); b=r(); dt=sum(b)-sum(a); print(int((dt-(b[3]-a[3]))*100/dt) if dt else 0)"]
            stdout: StdioCollector {
                onStreamFinished: {
                    var v = parseInt(this.text.trim());
                    if (!isNaN(v)) {
                        bar.cpuPct = v;
                        catCanvas.requestPaint();
                    }
                }
            }
        }
        Timer {
            interval: 1500
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: cpuProc.running = true
        }

        Process {
            id: ramProc
            command: ["python3", "-c", "m={l.split()[0]:int(l.split()[1]) for l in open(\"/proc/meminfo\") if l.startswith((\"MemTotal:\",\"MemAvailable:\"))}; print(f\"{(m[\"MemTotal:\"]-m[\"MemAvailable:\"])/1048576:.1f}G\")"]
            stdout: StdioCollector {
                onStreamFinished: {
                    var t = this.text.trim();
                    if (t.length > 0) bar.ramText = t;
                }
            }
        }
        Timer {
            interval: 2500
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: ramProc.running = true
        }

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.topMargin: 4
            radius: 12
            color: "#d90d0f15"
            border.color: "#44adc6ff"
            border.width: 1

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Repeater {
                    model: bar.workspaces
                    delegate: Rectangle {
                        width: modelData.is_active ? 32 : 20
                        height: 20
                        radius: modelData.is_active ? 10 : 7
                        color: modelData.is_active ? "#adc6ff" : (wsArea.containsMouse ? "#2c344a" : "#1f2433")
                        scale: modelData.is_active ? 1.05 : (wsArea.containsMouse ? 1.08 : 1.0)

                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.idx
                            color: modelData.is_active ? "#0d0f15" : "#94a3b8"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: modelData.is_active
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }

                        MouseArea {
                            id: wsArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(modelData.idx)])
                        }
                    }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 14

                Rectangle {
                    height: 22
                    width: cpuRow.implicitWidth + 14
                    radius: 8
                    color: "#1a1f2e"
                    anchors.verticalCenter: parent.verticalCenter

                    Row {
                        id: cpuRow
                        anchors.centerIn: parent
                        spacing: 6

                        Canvas {
                            id: catCanvas
                            width: 24
                            height: 16
                            anchors.verticalCenter: parent.verticalCenter
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                var col = bar.cpuPct > 70 ? "#ffb4ab" : "#adc6ff";
                                ctx.fillStyle = col;
                                ctx.strokeStyle = col;
                                ctx.lineCap = "round";
                                ctx.lineWidth = 2;

                                var f = bar.catFrame;
                                var bob = (f === 1 || f === 3) ? -1 : 0;

                                ctx.beginPath();
                                ctx.ellipse(7, 6 + bob, 9, 4.5, 0, 0, Math.PI * 2);
                                ctx.fill();

                                ctx.beginPath();
                                ctx.arc(17.5, 5.5 + bob, 2.7, 0, Math.PI * 2);
                                ctx.fill();

                                ctx.beginPath();
                                ctx.moveTo(15.5, 3.8 + bob);
                                ctx.lineTo(16.2, 1.2 + bob);
                                ctx.lineTo(17.5, 3.2 + bob);
                                ctx.lineTo(18.8, 1.2 + bob);
                                ctx.lineTo(19.6, 3.8 + bob);
                                ctx.fill();

                                ctx.beginPath();
                                ctx.moveTo(7.5, 7 + bob);
                                var tailY = (f % 2 === 0) ? 2.5 : 4.5;
                                ctx.quadraticCurveTo(3.5, 4 + bob, 2.5, tailY + bob);
                                ctx.stroke();

                                var legs = [
                                    [[8,10, 5,14],  [10,10, 9,14],  [14,10, 17,13], [15,10, 19,12]],
                                    [[8,10, 6,13],  [10,10, 11,14], [14,10, 16,14], [15,10, 18,13]],
                                    [[8,10, 10,14], [10,10, 12,13], [14,10, 12,14], [15,10, 14,14]],
                                    [[8,10, 11,13], [10,10, 8,14],  [14,10, 13,14], [15,10, 16,13]],
                                    [[8,10, 4,12],  [10,10, 7,13],  [14,10, 18,12], [15,10, 20,11]]
                                ][f];

                                ctx.lineWidth = 1.7;
                                for (var i = 0; i < legs.length; i++) {
                                    ctx.beginPath();
                                    ctx.moveTo(legs[i][0], legs[i][1] + bob);
                                    ctx.lineTo(legs[i][2], legs[i][3] + bob);
                                    ctx.stroke();
                                }
                            }
                        }

                        Text {
                            text: bar.cpuPct + "%"
                            color: "#e1e2eb"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Item {
                    width: clockLabel.implicitWidth + 8
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: clockLabel
                        anchors.centerIn: parent
                        text: clockHover.containsMouse ? bar.dateText : bar.clockText
                        color: clockHover.containsMouse ? "#adc6ff" : "#ffffff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: clockHover.containsMouse ? 11 : 13
                        font.bold: !clockHover.containsMouse
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }

                    MouseArea {
                        id: clockHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                    }
                }

                Rectangle {
                    height: 22
                    width: ramRow.implicitWidth + 14
                    radius: 8
                    color: "#1a1f2e"
                    anchors.verticalCenter: parent.verticalCenter

                    Row {
                        id: ramRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: "󰍛"
                            color: "#f4aeff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                        Text {
                            text: bar.ramText
                            color: "#e1e2eb"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Row {
                    spacing: 6
                    anchors.verticalCenter: parent.verticalCenter

                    Repeater {
                        model: SystemTray.items
                        delegate: Item {
                            width: 18
                            height: 18
                            Image {
                                anchors.fill: parent
                                source: modelData.icon
                                fillMode: Image.PreserveAspectFit
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.activate()
                            }
                        }
                    }
                }

                Rectangle {
                    width: 1
                    height: 14
                    color: "#334155"
                    anchors.verticalCenter: parent.verticalCenter
                }

                Row {
                    spacing: 6
                    anchors.verticalCenter: parent.verticalCenter

                    Repeater {
                        model: [
                            { icon: "󰆍", cmd: ["kitty"], col: "#adc6ff" },
                            { icon: "󰈹", cmd: ["librewolf"], col: "#b1c6f7" },
                            { icon: "󰉋", cmd: ["nautilus"], col: "#f4aeff" },
                            { icon: "󰍉", cmd: ["fuzzel"], col: "#e1e2eb" }
                        ]
                        delegate: Rectangle {
                            width: 24
                            height: 22
                            radius: 7
                            color: appArea.containsMouse ? "#2a3145" : "#1a1f2e"
                            scale: appArea.containsMouse ? 1.08 : 1.0
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                color: modelData.col
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                id: appArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(modelData.cmd)
                            }
                        }
                    }
                }
            }
        }
    }
}
