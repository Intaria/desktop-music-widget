import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

import Intaria.Design

// Развёрнутый вид: слева обложка 96×96, справа по вертикали по центру обложки —
// название, исполнитель и ряд «repeat · shuffle · громкость». Перемотки и
// transport здесь нет — они в панели.
Popup {
    id: root

    // AppletPopup хранит размер окна в конфиге апплета (popupWidth/popupHeight) и
    // при явном размере не подгоняет окно под содержимое. После смены сетки один
    // раз возвращаем естественный размер: сбрасываем сохранённый и правим живое
    // окно; дальше размер — за пользователем (попап ресайзабельный).
    readonly property int layoutVersion: 6
    property bool resetSize: false

    function fitWindow() {
        const win = fitItem.Window.window;
        if (!win || width <= 0 || height <= 0)
            return;
        // только после первой раскладки: до неё размеры ещё не посчитаны
        resetSize = false;
        win.width += implicitWidth - width;
        win.height += implicitHeight - height;
    }

    Item {
        id: fitItem
    }

    onWidthChanged: {
        if (resetSize)
            Qt.callLater(fitWindow);
    }

    Component.onCompleted: {
        resetSize = plasmoid.configuration.fullViewLayoutVersion !== layoutVersion;
        if (!resetSize)
            return;
        plasmoid.configuration.fullViewLayoutVersion = layoutVersion;
        plasmoid.configuration.popupWidth = 0;
        plasmoid.configuration.popupHeight = 0;
        plasmoid.configuration.writeConfig();
    }

    readonly property int coverSize: 96
    readonly property font titleFont: Qt.font(Object.assign({}, baseFont, {weight: Font.Bold}))
    readonly property real volumeLevel: Math.max(0, Math.min(1, player.volume))
    property real lastNonZeroVolume: 0

    // клик по динамику: выключить звук / вернуть прежний уровень
    function toggleMute() {
        if (volumeLevel > 0) {
            lastNonZeroVolume = volumeLevel;
            player.setVolume(0);
        } else {
            player.setVolume(lastNonZeroVolume > 0 ? lastNonZeroVolume : 0.5);
        }
    }

    readonly property string volumeIcon: {
        if (volumeLevel <= 0)
            return "audio-volume-muted";
        if (volumeLevel < 0.34)
            return "audio-volume-low";
        if (volumeLevel < 0.67)
            return "audio-volume-medium";
        return "audio-volume-high";
    }

    RowLayout {
        spacing: 16

        Item {
            Layout.preferredWidth: root.coverSize
            Layout.preferredHeight: root.coverSize
            Layout.alignment: Qt.AlignVCenter

            Image {
                id: cover
                anchors.fill: parent
                source: player.artUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(root.coverSize, root.coverSize)
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: cover.width
                        height: cover.height
                        radius: Design.radiusControl
                    }
                }
            }

            // без обложки — плитка с заливкой и маленькой нотой: форма обложки
            // читается, заглушка не перетягивает внимание
            Rectangle {
                anchors.fill: parent
                visible: cover.status !== Image.Ready
                radius: Design.radiusControl
                color: Design.surfaceCard

                Image {
                    anchors.centerIn: parent
                    width: Design.iconLarge
                    height: width
                    source: Design.iconsDir + "music-note.svg"
                    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                    layer.enabled: true
                    layer.effect: ColorOverlay {
                        color: Design.textMuted
                    }
                }
            }
        }

        ColumnLayout {
            // не уже ряда кнопок; длинное название обрезается, а не растягивает попап
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: controlsRow.implicitWidth
            spacing: 4

            // текст — в обёртке: его естественная ширина не должна задавать ширину зоны
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: titleLabel.implicitHeight

                PlasmaComponents3.Label {
                    id: titleLabel
                    anchors.fill: parent
                    text: player.title.length > 0 ? player.title : plasmoid.configuration.noMediaText
                    font: root.titleFont
                    color: Kirigami.Theme.textColor
                    elide: Text.ElideRight
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: artistLabel.visible ? artistLabel.implicitHeight : 0

                PlasmaComponents3.Label {
                    id: artistLabel
                    anchors.fill: parent
                    visible: player.artists.length > 0
                    text: player.artists
                    font: baseFont
                    color: Design.textMuted
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                id: controlsRow
                Layout.topMargin: 8
                spacing: 4

                IconButton {
                    enabled: player.canChangeLoopStatus
                    // глиф — по левому краю текста, а не по краю кнопки
                    Layout.leftMargin: -Math.round((size - iconSize) / 2)
                    iconSize: Design.iconLarge
                    source: Design.iconsDir + (player.loopStatus === Mpris.LoopStatus.Track ? "repeat-one.svg" : "repeat.svg")
                    active: player.loopStatus !== Mpris.LoopStatus.None
                    onClicked: {
                        let status = Mpris.LoopStatus.None;
                        if (player.loopStatus == Mpris.LoopStatus.None)
                            status = Mpris.LoopStatus.Track;
                        else if (player.loopStatus === Mpris.LoopStatus.Track)
                            status = Mpris.LoopStatus.Playlist;
                        player.setLoopStatus(status);
                    }
                }

                IconButton {
                    enabled: player.canChangeShuffle
                    iconSize: Design.iconLarge
                    source: Design.iconsDir + "shuffle.svg"
                    active: player.shuffle === Mpris.ShuffleStatus.On
                    onClicked: {
                        player.setShuffle(player.shuffle === Mpris.ShuffleStatus.Off ? Mpris.ShuffleStatus.On : Mpris.ShuffleStatus.Off);
                    }
                }

                Item {
                    Layout.preferredWidth: 8
                }

                IconButton {
                    source: root.volumeIcon
                    iconSize: Design.iconMedium
                    onClicked: root.toggleMute()
                }

                Slider {
                    Layout.preferredWidth: 96
                    from: 0
                    to: 1
                    value: root.volumeLevel
                    onMoved: v => player.setVolume(v)
                }
            }
        }
    }
}
