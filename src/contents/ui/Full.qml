import "./components"
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import Qt5Compat.GraphicalEffects

import Intaria.Design

Popup {
    id: root

    property string albumPlaceholder: plasmoid.configuration.albumPlaceholder
    property bool thumbnailVisible: plasmoid.configuration.fullViewThumbnailVisible

    readonly property int coverSize: 96

    // ширина из настроек — нижняя и верхняя граница; transport справа от обложки
    // задаёт минимально вмещающую ширину сам
    readonly property int maximumWidth: Math.max(plasmoid.configuration.fullViewMaxWidth, Layout.minimumWidth)
    Layout.minimumWidth: Math.max(plasmoid.configuration.fullViewMinWidth, row.implicitWidth + padding * 2)
    Layout.maximumWidth: maximumWidth
    Layout.preferredWidth: Layout.minimumWidth

    spacing: 12

    Slider {
        Layout.fillWidth: true
        from: 0
        to: player.songLength
        value: player.songPosition
        enabled: player.canSeek && player.songLength > 0
        onMoved: player.setPosition(value)
    }

    RowLayout {
        id: row
        spacing: 16

        Item {
            visible: root.thumbnailVisible
            Layout.preferredWidth: root.coverSize
            Layout.preferredHeight: root.coverSize
            Layout.alignment: Qt.AlignVCenter

            ImageWithPlaceholder {
                id: albumArt
                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                placeholderSource: root.albumPlaceholder
                imageSource: player.artUrl
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: albumArt.width
                        height: albumArt.height
                        radius: Design.radiusControl
                    }
                }
            }

            PlasmaComponents3.ToolTip {
                anchors.centerIn: parent
                text: player.canRaise ? i18n("Bring player to the front") : i18n("This player can't be raised")
                visible: !plasmoid.configuration.hideCanBeRaisedTooltip && coverMouseArea.containsMouse
            }

            MouseArea {
                id: coverMouseArea
                anchors.fill: parent
                cursorShape: player.canRaise ? Qt.PointingHandCursor : Qt.ArrowCursor
                hoverEnabled: true
                onClicked: {
                    if (player.canRaise)
                        player.raise();
                }
            }
        }

        SongAndArtistText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            textAlignment: Qt.AlignLeft
            scrollingSpeed: plasmoid.configuration.fullViewTextScrollingSpeed
            title: player.title
            artists: player.artists
            album: player.album
            textFont: baseFont
            titlePosition: plasmoid.configuration.fullTitlePosition
            artistsPosition: plasmoid.configuration.fullArtistsPosition
            albumPosition: plasmoid.configuration.fullAlbumPosition
            hideAlbumForSingles: plasmoid.configuration.fullHideAlbumForSingles
            scrollingEnabled: widget.expanded

            TextCopyArea {
                anchors.fill: parent
                text: player.title + " | " + player.artists
                helpText: i18n("Click to copy the track info")
            }
        }

        RowLayout {
            spacing: 4
            Layout.alignment: Qt.AlignVCenter

            IconButton {
                visible: player.canGoPrevious
                source: "media-skip-backward"
                onClicked: player.previous()
            }

            // play — единственный акцентный элемент: активное действие
            Item {
                implicitWidth: 40
                implicitHeight: 40

                readonly property bool hovered: playArea.containsMouse
                readonly property bool down: playArea.pressed
                readonly property bool enabledPlay: player.playbackStatus === Mpris.PlaybackStatus.Playing ? player.canPause : player.canPlay

                enabled: enabledPlay

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Kirigami.Theme.highlightColor
                    opacity: parent.enabled ? 1 : Design.disabledAlpha
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Kirigami.Theme.textColor
                    opacity: parent.down ? Design.pressedAlpha : parent.hovered ? Design.hoverAlpha : 0
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Design.iconMedium
                    height: width
                    source: player.playbackStatus === Mpris.PlaybackStatus.Playing ? "media-playback-pause" : "media-playback-start"
                    isMask: true
                    color: Design.badgeText
                }

                MouseArea {
                    id: playArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: player.playPause()
                }
            }

            IconButton {
                visible: player.canGoNext
                source: "media-skip-forward"
                onClicked: player.next()
            }

        }
    }
}
