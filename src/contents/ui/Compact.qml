import "./components"
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris


Item {
    id: compact

    readonly property bool horizontal: widget.formFactor === PlasmaCore.Types.Horizontal

    Layout.preferredWidth: horizontal ? grid.implicitWidth + lengthMargin * 2 : grid.implicitWidth
    Layout.preferredHeight: !horizontal ? grid.implicitHeight + lengthMargin * 2 : grid.implicitHeight
    Layout.minimumWidth: Layout.preferredWidth
    Layout.minimumHeight: Layout.preferredHeight
    Layout.fillHeight: horizontal
    Layout.fillWidth: !horizontal

    readonly property int widgetThickness: horizontal ? height : width
    readonly property int controlsSize: Math.round(widgetThickness * plasmoid.configuration.panelControlsSizeRatio)
    readonly property bool spaceBetweenControlsInPanel: plasmoid.configuration.spaceBetweenControlsInPanel
    readonly property int iconSize: Math.round(widgetThickness * plasmoid.configuration.panelIconSizeRatio)
    readonly property int lengthMargin: Math.round((widgetThickness - Math.max(controlsSize, iconSize))) / 2
    readonly property int controlsSpacing: spaceBetweenControlsInPanel ? Kirigami.Units.smallSpacing : 0

    readonly property real songProgress: player.songLength > 0 ? Math.max(0, Math.min(1, player.songPosition / player.songLength)) : 0
    readonly property real volumeLevel: Math.max(0, Math.min(1, player.volume))
    property bool volumeExpanded: false

    readonly property bool colorsFromAlbumCover: plasmoid.configuration.colorsFromAlbumCover
    readonly property int panelBackgroundRadius: plasmoid.configuration.panelBackgroundRadius
    readonly property bool useImageColors: panelIcon.imageReady && panelIcon.type == PanelIcon.Type.Image && colorsFromAlbumCover
    readonly property color imageColor: useImageColors ? panelIcon.imageColor : Kirigami.Theme.textColor
    readonly property color backgroundColorFromImage: Kirigami.ColorUtils.tintWithAlpha(imageColor, "black", 0.5)
    property color backgroundColor: useImageColors ? backgroundColorFromImage : "transparent"
    readonly property var backgroundColorBrightness: Kirigami.ColorUtils.brightnessForColor(backgroundColor)
    readonly property color contrastColor: backgroundColorBrightness === Kirigami.ColorUtils.Dark ? "white" : "black"
    readonly property color foregroundColorFromImage: Kirigami.ColorUtils.tintWithAlpha(imageColor, contrastColor, .6)
    property color foregroundColor: useImageColors ? foregroundColorFromImage : Kirigami.Theme.textColor

    Behavior on backgroundColor {
        ColorAnimation {
            duration: Kirigami.Units.longDuration
        }
    }

    Behavior on foregroundColor {
        ColorAnimation {
            duration: Kirigami.Units.longDuration
        }
    }

    function seekAt(ratio) {
        if (!player.canSeek || player.songLength <= 0 || !Number.isFinite(ratio)) {
            return;
        }
        player.setPosition(Math.max(0, Math.min(1, ratio)) * player.songLength);
    }

    function volumeAt(ratio) {
        if (!Number.isFinite(ratio)) {
            return;
        }
        player.setVolume(Math.max(0, Math.min(1, ratio)));
    }

    Timer {
        interval: 500
        running: player.playbackStatus === Mpris.PlaybackStatus.Playing
        repeat: true
        onTriggered: player.updatePosition()
    }

    Rectangle {
        anchors.fill: parent
        color: backgroundColor
        Item {
            width: horizontal ? parent.width : parent.width
            height: horizontal ? parent.height : parent.height
            Rectangle {
                id: progress
                color: foregroundColor
                height: horizontal ? parent.height : parent.height * (player.songPosition / player.songLength)
                width: horizontal ? parent.width * (player.songPosition / player.songLength) : parent.width
                visible: plasmoid.configuration.mediaProgressInPanel
                opacity: player.playbackStatus === Mpris.PlaybackStatus.Playing ? 0.15 : 0.07
            }
        }
    }
    layer.enabled: compact.panelBackgroundRadius > 0 && (!Qt.colorEqual(backgroundColor, "transparent") || plasmoid.configuration.mediaProgressInPanel)
    layer.effect: OpacityMask {
        maskSource: Item {
            width: compact.width
            height: compact.height
            Rectangle {
                anchors.fill: parent
                radius: compact.panelBackgroundRadius
            }
        }
    }

    MouseAreaWithWheelHandler {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
        propagateComposedEvents: true

        onClicked: (mouse) => {
            switch (mouse.button) {
            case Qt.MiddleButton:
                player.playPause()
                break;
            case Qt.BackButton:
                if (player.canGoPrevious) {
                    player.previous();
                }
                break
            case Qt.ForwardButton:
                if (player.canGoNext) {
                    player.next();
                }
                break
            default:
                if (compact.volumeExpanded) {
                    compact.volumeExpanded = false;
                } else if (mouse.modifiers & Qt.ControlModifier) {
                    if (player.canRaise) player.raise()
                } else {
                    widget.expanded = !widget.expanded;
                }
            }
        }

        onWheelUp: {
            player.changeVolume(plasmoid.configuration.volumeStep / 100, true);
        }

        onWheelDown: {
            player.changeVolume(-plasmoid.configuration.volumeStep / 100, true);
        }
    }

    GridLayout {
        id: grid

        columns: horizontal ? grid.visibleChildren.length : 1
        rows: horizontal ? 1 : grid.visibleChildren.length
        columnSpacing: Kirigami.Units.mediumSpacing
        rowSpacing: Kirigami.Units.mediumSpacing

        anchors.leftMargin: horizontal ? lengthMargin: 0
        anchors.rightMargin: horizontal ? lengthMargin : 0
        anchors.bottomMargin: horizontal ? 0: lengthMargin
        anchors.topMargin: horizontal ? 0 : lengthMargin
        anchors.fill: parent

        PanelIcon {
            id: panelIcon
            visible: plasmoid.configuration.iconInPanel

            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

            size: compact.iconSize
            icon: plasmoid.configuration.panelIcon
            imageUrl: player.artUrl
            imageRadius: plasmoid.configuration.albumCoverRadius
            fallbackToIconWhenImageNotAvailable: plasmoid.configuration.fallbackToIconWhenArtNotAvailable
            type: {
                if (!plasmoid.configuration.useAlbumCoverAsPanelIcon) {
                    return PanelIcon.Type.Icon;
                }
                return PanelIcon.Type.Image;
            }
        }

        GridLayout {
            columns: horizontal ? visibleChildren.length : 1
            rows: horizontal ? 1 : visibleChildren.length
            columnSpacing: compact.controlsSpacing
            rowSpacing: compact.controlsSpacing

            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

            PlasmaComponents3.ToolButton {
                visible: plasmoid.configuration.skipBackwardControlInPanel
                Layout.alignment : Qt.AlignVCenter | Qt.AlignHCenter

                enabled: player.canGoPrevious
                icon.name: "media-skip-backward"
                icon.color: foregroundColor
                implicitWidth: compact.controlsSize
                implicitHeight: compact.controlsSize
                onClicked: {
                    compact.volumeExpanded = false;
                    player.previous();
                }
            }

            PlasmaComponents3.ToolButton {
                visible: plasmoid.configuration.playPauseControlInPanel
                Layout.alignment : Qt.AlignVCenter | Qt.AlignHCenter

                enabled: player.playbackStatus === Mpris.PlaybackStatus.Playing ? player.canPause : player.canPlay
                implicitWidth: compact.controlsSize
                implicitHeight: compact.controlsSize
                icon.name: player.playbackStatus === Mpris.PlaybackStatus.Playing ? "media-playback-pause" : "media-playback-start"
                icon.color: foregroundColor
                onClicked: {
                    compact.volumeExpanded = false;
                    player.playPause();
                }
            }

            PlasmaComponents3.ToolButton {
                visible: plasmoid.configuration.skipForwardControlInPanel
                Layout.alignment : Qt.AlignVCenter | Qt.AlignHCenter

                enabled: player.canGoNext
                implicitWidth: compact.controlsSize
                implicitHeight: compact.controlsSize
                icon.name: "media-skip-forward"
                icon.color: foregroundColor
                onClicked: {
                    compact.volumeExpanded = false;
                    player.next();
                }
            }
        }

        ColumnLayout {
            id: songBlock
            visible: plasmoid.configuration.songTextInPanel
            spacing: 6

            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
            Layout.preferredWidth: horizontal ? plasmoid.configuration.maxSongWidthInPanel : -1
            Layout.fillWidth: !horizontal

            ScrollingText {
                id: songTitle
                Layout.alignment: plasmoid.configuration.songTextAlignment

                maxWidth: songBlock.width
                text: player.title.length > 0 ? player.title : plasmoid.configuration.noMediaText
                font: baseFont
                color: compact.foregroundColor
                overflowBehaviour: plasmoid.configuration.textScrollingBehaviour
                speed: plasmoid.configuration.textScrollingSpeed
                scrollResetOnPause: plasmoid.configuration.textScrollingResetOnPause
                scrollingEnabled: plasmoid.configuration.textScrollingEnabled
                forcePauseScrolling: plasmoid.configuration.pauseTextScrollingWhileMediaIsNotPlaying
                    && player.playbackStatus !== Mpris.PlaybackStatus.Playing
                truncateStyle: plasmoid.configuration.compactTruncatedTextStyle

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        compact.volumeExpanded = false;
                        widget.expanded = !widget.expanded;
                    }
                }
            }

            Item {
                id: progressTrack
                Layout.fillWidth: true
                Layout.preferredHeight: 3

                Rectangle {
                    anchors.fill: parent
                    color: Kirigami.Theme.disabledTextColor
                }

                Rectangle {
                    width: parent.width * compact.songProgress
                    height: parent.height
                    color: Kirigami.Theme.highlightColor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        compact.volumeExpanded = false;
                        compact.seekAt(mouse.x / progressTrack.width);
                    }
                    onPositionChanged: (mouse) => {
                        if (pressed) compact.seekAt(mouse.x / progressTrack.width)
                    }
                }
            }
        }

        GridLayout {
            columns: horizontal ? visibleChildren.length : 1
            rows: horizontal ? 1 : visibleChildren.length
            columnSpacing: compact.controlsSpacing
            rowSpacing: compact.controlsSpacing

            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter

            PlasmaComponents3.ToolButton {
                enabled: player.canChangeLoopStatus
                Layout.alignment : Qt.AlignVCenter | Qt.AlignHCenter

                implicitWidth: compact.controlsSize
                implicitHeight: compact.controlsSize
                icon.source: Qt.resolvedUrl(player.loopStatus === Mpris.LoopStatus.Track
                    ? "assets/media-playlist-repeat-song.svg" : "assets/media-playlist-repeat.svg")
                icon.color: foregroundColor
                opacity: player.loopStatus !== Mpris.LoopStatus.None ? 1.0 : 0.45
                onClicked: () => {
                    compact.volumeExpanded = false;
                    let status = Mpris.LoopStatus.None;
                    if (player.loopStatus == Mpris.LoopStatus.None)
                        status = Mpris.LoopStatus.Track;
                    else if (player.loopStatus === Mpris.LoopStatus.Track)
                        status = Mpris.LoopStatus.Playlist;
                    player.setLoopStatus(status);
                }
            }

            PlasmaComponents3.ToolButton {
                enabled: player.canChangeShuffle
                Layout.alignment : Qt.AlignVCenter | Qt.AlignHCenter

                implicitWidth: compact.controlsSize
                implicitHeight: compact.controlsSize
                icon.source: Qt.resolvedUrl("assets/media-playlist-shuffle.svg")
                icon.color: foregroundColor
                opacity: player.shuffle === Mpris.ShuffleStatus.On ? 1.0 : 0.45
                onClicked: {
                    compact.volumeExpanded = false;
                    player.setShuffle(player.shuffle === Mpris.ShuffleStatus.Off ? Mpris.ShuffleStatus.On : Mpris.ShuffleStatus.Off);
                }
            }

            PlasmaComponents3.ToolButton {
                id: volumeButton
                Layout.alignment : Qt.AlignVCenter | Qt.AlignHCenter

                implicitWidth: compact.controlsSize
                implicitHeight: compact.controlsSize
                icon.name: "audio-volume-high"
                icon.color: compact.volumeLevel > 0 ? foregroundColor : Kirigami.Theme.disabledTextColor
                onClicked: compact.volumeExpanded = !compact.volumeExpanded
            }
        }
    }

    PlasmaCore.Dialog {
        id: volumeDialog
        visible: compact.volumeExpanded
        location: widget.location
        type: PlasmaCore.Dialog.AppletPopup
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        visualParent: volumeButton

        onVisibleChanged: {
            if (!visible) {
                compact.volumeExpanded = false;
            }
        }

        Item {
            id: volumePopup
            width: volumeSlider.implicitWidth + Kirigami.Units.smallSpacing
            height: compact.controlsSize * 3

            Rectangle {
                anchors.fill: parent
                radius: compact.panelBackgroundRadius
                color: Kirigami.Theme.backgroundColor
                opacity: 0.9
            }

            PlasmaComponents3.Slider {
                id: volumeSlider
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing / 2
                orientation: Qt.Vertical
                from: 0
                to: 1
                value: compact.volumeLevel
                onMoved: compact.volumeAt(value)
                onPressedChanged: {
                    if (!pressed) {
                        compact.volumeAt(value)
                    }
                }
            }
        }
    }
}
