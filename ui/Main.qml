import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Window

ApplicationWindow {
    id: win
    visible: true
    width: 1100; height: 610
    minimumWidth: 860; minimumHeight: 450
    title: "Torrent Studio"
    color: "#04151f"
    property color accent: "#17c4df"
    property color fg: "#eaf7fa"
    property color muted: "#a9c5cf"
    property string selectedKey: ""
    property int filterIndex: 0
    property var filters: ["Tutti", "In download", "Completati", "In pausa", "In seeding"]
    property var icons: ["▣", "↓", "✓", "Ⅱ", "↑"]
    property var allRows: backend ? backend.rows : []
    function matches(r,i) {
        return i === 0 || (i === 1 && !r.done && !r.paused) || (i === 2 && r.done) || (i === 3 && r.paused) || (i === 4 && r.seeding)
    }
    function count(i) { return allRows.filter(r => matches(r,i)).length }
    property var shown: allRows.filter(r => matches(r, filterIndex) && r.name.toLowerCase().includes(search.text.toLowerCase()))
    function human(n) {
        if (!n) return "—"
        var units = [" B"," KB"," MB"," GB"," TB"]; var i=0
        while(n>=1024 && i<4){n/=1024;i++}
        return n.toFixed(i===0?0:1).replace(".",",")+units[i]
    }
    function rate(n) { return n ? human(n)+"/s" : "—" }
    function eta(r) {
        if (r.done) return "Completato"
        if (r.paused) return "In pausa"
        if (!r.down) return r.status
        var n=Math.ceil(r.remaining/r.down)
        return n>=3600? Math.floor(n/3600)+"h "+Math.floor(n%3600/60)+"m" : Math.floor(n/60)+"m "+n%60+"s"
    }
    function sum(k) { return allRows.reduce((n,r)=>n+r[k],0) }
    component InkButton: Button {
        id: b
        flat: true
        font.pixelSize: 15
        contentItem: Text {text:b.text; color:b.enabled?win.fg:"#67848c"; font:b.font; horizontalAlignment:Text.AlignHCenter; verticalAlignment:Text.AlignVCenter}
        background: Rectangle { radius:7; color:b.down?"#104b60":b.hovered?"#0c3446":"#072532"; border.color:b.hovered?"#278b9d":"transparent" }
    }
    component CellText: Text {
        color: win.fg; font.pixelSize: 14; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter
    }
    FileDialog {
        id: picker; title: "Importa file torrent"; fileMode: FileDialog.OpenFiles
        nameFilters: ["File torrent (*.torrent)"]
        onAccepted: { for (var i=0;i<selectedFiles.length;i++) backend.addFile(selectedFiles[i]) }
    }
    Dialog {
        id: magnet; title: "Aggiungi magnet"; modal:true; anchors.centerIn:parent
        standardButtons: Dialog.Ok | Dialog.Cancel
        width: Math.min(win.width-60,620)
        contentItem: TextField {id: uri; placeholderText:"magnet:?xt=urn:btih:…"; selectByMouse:true}
        onOpened: {uri.text=""; uri.forceActiveFocus()}
        onAccepted: backend.add(uri.text)
    }
    Dialog {
        id: settings; title:"Impostazioni"; modal:true; anchors.centerIn:parent
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: ColumnLayout {
            Label {text:"Limiti di velocità in KB/s (0 = illimitato)"}
            Label {text:"Download"} SpinBox {id: dl; from:0; to:1000000; editable:true}
            Label {text:"Upload"} SpinBox {id: ul; from:0; to:1000000; editable:true}
            Label {text:"I file sono salvati nella cartella Download accanto al programma."}
        }
        onAccepted: backend.limits(dl.value,ul.value)
    }
    Dialog {
        id: removal; title:"Rimuovere il torrent?"; anchors.centerIn:parent; modal:true
        standardButtons:Dialog.Yes | Dialog.No
        Label {text:"I file scaricati verranno conservati."}
        onAccepted: {backend.action("remove",selectedKey);selectedKey=""}
    }
    Dialog {
        id: notice; title:"Torrent Studio"; anchors.centerIn:parent; modal:true
        standardButtons:Dialog.Ok; width:Math.min(win.width-60,560)
        contentItem: Text {id: message; wrapMode:Text.Wrap; color:win.fg}
    }
    Connections {target:backend; function onError(s) {message.text=s;notice.open()}}
    palette.window:"#071d29"; palette.base:"#0a2432"; palette.text:fg
    palette.windowText:fg; palette.button:"#103345"; palette.buttonText:fg; palette.highlight:accent; palette.highlightedText:"#021721"
    ColumnLayout {
        anchors.fill:parent; spacing:0
        Rectangle {
            Layout.fillWidth:true; height:54; color:"#030f17"
            RowLayout {anchors.fill:parent; anchors.leftMargin:22; anchors.rightMargin:20; spacing:10
                Rectangle {width:30;height:30;radius:15;color:"transparent";border.width:2;border.color:accent
                    Text {anchors.centerIn:parent;text:"↓";color:accent;font.pixelSize:24;font.bold:true}
                }
                Text {text:"Torrent Studio";color:fg;font.pixelSize:20;font.bold:true}
                Item {Layout.fillWidth:true}
            }
        }
        RowLayout {
            Layout.fillWidth:true; Layout.fillHeight:true; spacing:0
            Rectangle {
                Layout.preferredWidth:205; Layout.fillHeight:true; color:"#041923"
                ColumnLayout {
                    anchors.fill:parent; anchors.margins:12; spacing:8
                    Repeater {
                        model:5
                        delegate: Rectangle {
                            required property int index
                            Layout.fillWidth:true; height:36;radius:6
                            color:win.filterIndex===index?"#0c9db1": hover.containsMouse?"#0b3040":"transparent"
                            RowLayout { anchors.fill:parent; anchors.margins:10
                                Text {text:icons[index];color:filterIndex===index?"#001e27":fg;font.pixelSize:18;Layout.preferredWidth:22}
                                Text {text:filters[index]+" ("+count(index)+")";color:filterIndex===index?"#001e27":fg;font.pixelSize:14;Layout.fillWidth:true}
                            }
                            MouseArea {id:hover;anchors.fill:parent;hoverEnabled:true;onClicked:filterIndex=index}
                        }
                    }
                    Rectangle {Layout.fillWidth:true;height:1;color:"#244552"}
                    InkButton {Layout.fillWidth:true;text:"◇  Etichette";enabled:false; ToolTip.visible:hovered;ToolTip.text:"Disponibile in una versione successiva"}
                    InkButton {Layout.fillWidth:true;text:"⚙  Impostazioni";onClicked:settings.open()}
                    Item {Layout.fillHeight:true}
                }
            }
            Rectangle {
                Layout.fillWidth:true; Layout.fillHeight:true
                gradient: Gradient {GradientStop{position:0;color:"#061b29"} GradientStop{position:.75;color:"#041a27"} GradientStop{position:1;color:"#03506a"}}
                ColumnLayout {
                    anchors.fill:parent; spacing:0
                    Rectangle {
                        Layout.fillWidth:true;height:57;color:"#062535"
                        RowLayout {
                            anchors.fill:parent;anchors.margins:9;spacing:7
                            InkButton {text:"+  Aggiungi";onClicked:picker.open()}
                            InkButton {text:"↗  Magnet";onClicked:magnet.open()}
                            InkButton {text:"▶";enabled:selectedKey!=="";onClicked:backend.action("resume",selectedKey);ToolTip.visible:hovered;ToolTip.text:"Riprendi"}
                            InkButton {text:"Ⅱ";enabled:selectedKey!=="";onClicked:backend.action("pause",selectedKey);ToolTip.visible:hovered;ToolTip.text:"Pausa"}
                            InkButton {text:"×";enabled:selectedKey!=="";onClicked:removal.open();ToolTip.visible:hovered;ToolTip.text:"Rimuovi"}
                            Item {Layout.fillWidth:true}
                            TextField {id:search;Layout.preferredWidth:156;placeholderText:"Cerca...";font.pixelSize:14; background:Rectangle{radius:17;color:"#071c2a";border.color:"#406170"}}
                        }
                    }
                    Rectangle {
                        Layout.fillWidth:true;height:38;color:"#051a26"
                        RowLayout {anchors.fill:parent;anchors.leftMargin:14;anchors.rightMargin:12;spacing:8
                            CellText {text:"Nome";Layout.fillWidth:true}
                            CellText {text:"Dimensione";Layout.preferredWidth:83}
                            CellText {text:"Avanzamento";Layout.preferredWidth:136}
                            CellText {text:"Velocità ↓";Layout.preferredWidth:82}
                            CellText {text:"Velocità ↑";Layout.preferredWidth:82}
                            CellText {text:"ETA";Layout.preferredWidth:100}
                        }
                    }
                    ListView {
                        id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;model:shown
                        ScrollBar.vertical: ScrollBar {}
                        delegate: Rectangle {
                            required property var modelData
                            width:list.width;height:49;color:selectedKey===modelData.key?"#12465a":"transparent"
                            Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:1;color:"#123341"}
                            RowLayout {anchors.fill:parent;anchors.leftMargin:14;anchors.rightMargin:12;spacing:8
                                CellText {text:"♧  "+modelData.name;Layout.fillWidth:true}
                                CellText {text:human(modelData.size);Layout.preferredWidth:83}
                                RowLayout {Layout.preferredWidth:136;spacing:6
                                    Rectangle {Layout.fillWidth:true;height:12;radius:5;color:"#123643"
                                        Rectangle {width:parent.width*Math.min(1,Math.max(0,modelData.progress));height:parent.height;radius:5;color:accent}
                                    }
                                    CellText {text:Math.floor(modelData.progress*100)+"%";Layout.preferredWidth:40}
                                }
                                CellText {text:rate(modelData.down);Layout.preferredWidth:82}
                                CellText {text:rate(modelData.up);Layout.preferredWidth:82}
                                CellText {text:eta(modelData);Layout.preferredWidth:100}
                            }
                            MouseArea {anchors.fill:parent;onClicked:selectedKey=modelData.key}
                        }
                        Text {anchors.centerIn:parent;visible:list.count===0;text:search.text?"Nessun risultato":"Aggiungi un torrent o un link magnet";color:muted;font.pixelSize:16}
                        DropArea {anchors.fill:parent; onDropped: function(drop) {for(var i=0;i<drop.urls.length;i++) backend.addFile(drop.urls[i]);drop.acceptProposedAction()}}
                    }
                    Rectangle {
                        Layout.fillWidth:true;height:43;color:"#04212e"
                        RowLayout {anchors.fill:parent;anchors.margins:12;spacing:22
                            Text {text:"↓ "+rate(sum("down"));color:accent;font.pixelSize:14}
                            Text {text:"↑ "+rate(sum("up"));color:fg;font.pixelSize:14}
                            Item{Layout.fillWidth:true}
                            Text {text:"Peer: "+sum("peers");color:fg;font.pixelSize:13}
                            Text {text:"Seed: "+sum("seeds");color:fg;font.pixelSize:13}
                        }
                    }
                }
            }
        }
    }
}
