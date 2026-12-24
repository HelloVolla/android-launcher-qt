import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Controls.Universal 2.12
import QtQuick.Controls.Styles 1.4
import QtQuick.Window 2.2
import QtGraphicalEffects 1.12
import QtPositioning 5.11
import Qt.labs.settings 1.0
import FileIO 1.0
import AndroidNative 1.0 as AN

LauncherPage {
    id: springBoard
    anchors.fill: parent

    property string textInput
    property bool textFocus
    property real menuheight: mainView.largeFontSize * 7 + mainView.innerSpacing * 10.5
    property real menuWidth: 400.0
    property var textInputArea
    property var selectedObj
    property var headline

    property var eventGlossar: [qsTr("Sunday"), qsTr("Monday"), qsTr("Tuesday"), qsTr("Wednesday"), qsTr("Thursday"), qsTr("Friday"),
                                qsTr("Saturday"), qsTr("tomorrow")]
    property var eventRegex
    property var plugins: new Array
    property var appButtons: new Array
    property var androidWidgetInstances: []
    property bool androidWidgetEditMode: false
    property bool springboardPageActive: mainView.currentIndex === mainView.swipeIndex.Springboard
    property bool compactWidgetLayout: width < 600
    property string androidWidgetLayoutMode: compactWidgetLayout ? "compact" : "expanded"
    property bool shortcutMenuOpen: false
    property int widgetGridSize: 16
    property real widgetHeaderClearance: mainView.innerSpacing + 8 + 50
    property real phoneAndroidWidgetSpacing: 12
    property real phoneAndroidWidgetMargin: 16
    property real phoneWidgetsPlaceholderTop: 0
    property int builtInGestureIndex: -1
    property bool builtInGestureResizing: false
    property real builtInGestureStartX: 0
    property real builtInGestureStartY: 0
    property real builtInGestureStartSize: 0
    property real builtInGesturePointerX: 0
    property real builtInGesturePointerY: 0

    property bool defaultSuggestions: false
    property bool dotShortcut: true
    property bool roundedShortcutMenu: true

    onTextInputChanged: {
        console.log("Springboard | text input changed")
        listModel.update()
        updateSearchResultsVisibility()
        Qt.callLater(updateAllBuiltInWidgetBounds)
    }

    onTextFocusChanged: Qt.callLater(updateAllBuiltInWidgetBounds)
    onShortcutMenuOpenChanged: Qt.callLater(updateAllBuiltInWidgetBounds)
    onPhoneWidgetsPlaceholderTopChanged: Qt.callLater(updateWidgetEditTouchArea)

    Component.onCompleted: {
        listModel.update()
        shortcutMenu.updateShortcuts(mainView.getActions())
        var eventRegexStr = "^("
        for (var i = 0; i < eventGlossar.length; i++) {
            eventRegexStr = eventRegexStr.concat(eventGlossar[i].toLowerCase())
            if (i < eventGlossar.length - 1) eventRegexStr = eventRegexStr.concat("|")
        }
        eventRegexStr = eventRegexStr.concat(")\\s(\\d{1,2}\\:?\\d{0,2})\\s?(am|pm|uhr)?(\\s-\\s)?(\\d{1,2}\\:?\\d{0,2})?\\s(am|pm|uhr)?\\s?(\\S(.*\\n?)*)")
        eventRegex = new RegExp(eventRegexStr, "im")

        var installedPlugins = mainView.getInstalledPlugins()
        for (i = 0; i < installedPlugins.length; i++) {
            addPlugin(mainView.getInstalledPluginSource(installedPlugins[i].id), installedPlugins[i].id)
        }
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.list",
                                     {"layoutMode": androidWidgetLayoutMode})
    }

    onAndroidWidgetLayoutModeChanged: {
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.list",
                                     {"layoutMode": androidWidgetLayoutMode})
        Qt.callLater(updateAllBuiltInWidgetBounds)
    }

    onSpringboardPageActiveChanged: {
        if (!springboardPageActive && androidWidgetEditMode) {
            AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.editMode",
                                         {"enabled": false})
        }
        Qt.callLater(updateAllBuiltInWidgetBounds)
    }

    onAndroidWidgetEditModeChanged: {
        Qt.callLater(updateAllBuiltInWidgetBounds)
        Qt.callLater(updateWidgetEditTouchArea)
    }

    Connections {
        target: Qt.inputMethod
        onKeyboardRectangleChanged: {
            console.debug("Springboard | Keyboard rectangle: " + Qt.inputMethod.keyboardRectangle + ", focus: " + textInputArea.activeFocus)
            if (Qt.rect(0, 0, 0, 0) === Qt.inputMethod.keyboardRectangle && textInputArea.activeFocus) {
                console.debug("Springboard | Reactivate keyboard")
                Qt.inputMethod.show()
            }
        }
    }

    Connections {
        target: AN.SystemDispatcher
        onDispatched: {
            if (type === "volla.launcher.androidWidgetsChanged") {
                springBoard.androidWidgetInstances = message.widgets || []
            } else if (type === "volla.launcher.androidWidgetLayoutChanged") {
                if (message.layoutMode !== springBoard.androidWidgetLayoutMode) return
                var widgets = springBoard.androidWidgetInstances.slice()
                for (var i = 0; i < widgets.length; i++) {
                    if (widgets[i].id === message.id) {
                        var widget = widgets[i]
                        widgets[i] = {
                            "id": widget.id,
                            "label": widget.label,
                            "packageName": widget.packageName,
                            "minWidth": widget.minWidth,
                            "minHeight": widget.minHeight,
                            "minResizeWidth": widget.minResizeWidth,
                            "minResizeHeight": widget.minResizeHeight,
                            "resizeMode": widget.resizeMode,
                            "layoutMode": message.layoutMode,
                            "hasSavedLayout": true,
                            "x": message.x,
                            "y": message.y,
                            "width": message.width,
                            "height": message.height
                        }
                        springBoard.androidWidgetInstances = widgets
                        break
                    }
                }
            } else if (type === "volla.launcher.androidWidgetEditModeChanged") {
                var enabled = message.enabled === true
                if (springBoard.androidWidgetEditMode !== enabled) {
                    springBoard.androidWidgetEditMode = enabled
                    mainView.androidWidgetEditMode = enabled
                    if (mainView.useVibration) {
                        AN.SystemDispatcher.dispatch("volla.launcher.vibrationAction",
                                                     {"duration": mainView.vibrationDuration})
                    }
                }
            }
        }
    }

    function updateShortcuts(actions) {
        shortcutMenu.updateShortcuts(actions)
    }

    function updateSearchResultsVisibility() {
        AN.SystemDispatcher.dispatch(
                    "volla.launcher.androidWidget.modalVisibility",
                    {"id": "springboard-search-results",
                     "visible": textInput.trim().length > 0})
    }

    function updateShortcutMenuState(opened) {
        if (shortcutMenuOpen !== opened) {
            shortcutMenuOpen = opened
            AN.SystemDispatcher.dispatch(
                        "volla.launcher.androidWidget.modalVisibility",
                        {"id": "springboard-shortcut-menu", "visible": opened})
        }
        if (opened) {
            var verticalInset = roundedShortcutMenu ? mainView.innerSpacing * 2 : 0
            var contentHeight = shortcutColumn.shortcutLabels.length * shortcutColumn.shortcutLabelheight + mainView.innerSpacing * 2
            var maxHeight = springBoard.height * 0.80
            var finalHeight = Math.min(contentHeight + verticalInset * 2, maxHeight)
            shortcutMenu.width = Screen.desktopAvailableWidth > 445 ? springBoard.menuWidth : springBoard.width
            shortcutMenu.height = finalHeight
            shortcutBackground.width = roundedShortcutMenu ? shortcutMenu.width - mainView.innerSpacing * 4 : shortcutMenu.width
            shortcutBackground.height = finalHeight - verticalInset * 2
            shortcutFlickable.scrollBarOpacity = finalHeight < maxHeight ? 0 : 0.3
            shortcutFlickable.opacity = 1
            shortcutFlickable.contentY = 0
        } else {
            shortcutBackground.width = dotShortcut ? mainView.innerSpacing * 2 : parent.width
            shortcutBackground.height = dotShortcut ? mainView.innerSpacing * 2 : mainView.innerSpacing
            shortcutFlickable.opacity = 0
            shortcutMenu.width = dotShortcut ? mainView.innerSpacing * 4 : mainView.innerSpacing * 3
            shortcutMenu.height = dotShortcut ? mainView.innerSpacing * 4 : mainView.innerSpacing * 3
        }
    }

    function updateWidgets(widgetId, isVisible) {
        switch (widgetId) {
            case 0:
                widgetsSettings.weatherWgtIsVisible = isVisible
                break
            case 1:
                widgetsSettings.clockWgtIsVisible = isVisible
                break
            case 2:
                widgetsSettings.noteWgtIsVisible = isVisible
                break
            case 3:
                widgetsSettings.dialerWgtIsVisible = isVisible
                break
            default:
                return
        }
        widgetsSettings.sync()
    }

    function updateHeadlineColor() {
        springBoard.headline.color = mainView.fontColor
    }

    function widgetSafeBottomY() {
        return Math.max(0, Math.min(rootMenuButton.mapToItem(springBoard, 0, 0).y -
                                    mainView.innerSpacing, springBoard.height))
    }

    function snapWidgetCoordinate(value, minValue, maxValue) {
        if (maxValue <= minValue) return Math.max(minValue, Math.min(value, maxValue))
        var snapped = Math.round(value / widgetGridSize) * widgetGridSize
        var firstGridValue = Math.ceil(minValue / widgetGridSize) * widgetGridSize
        var lastGridValue = Math.floor(maxValue / widgetGridSize) * widgetGridSize
        if (firstGridValue > lastGridValue)
            return Math.max(minValue, Math.min(value, maxValue))
        return Math.max(firstGridValue, Math.min(snapped, lastGridValue))
    }

    function snapWidgetExtent(origin, extent, minExtent, maxExtent) {
        var edge = snapWidgetCoordinate(origin + extent, origin + minExtent,
                                        origin + maxExtent)
        return Math.max(minExtent, edge - origin)
    }

    function builtInWidgetName(index) {
        return ["weather", "clock", "note", "dialer"][index]
    }

    function builtInWidget(index) {
        return [weatherWidget, clockWidget, noteWidget, dialWidget][index]
    }

    function builtInWidgetZ(index) {
        var order = String(widgetsSettings.builtInWidgetOrder).split(",")
        var position = order.indexOf(String(index))
        return position < 0 ? index : position
    }

    function promoteBuiltInWidget(index) {
        var order = String(widgetsSettings.builtInWidgetOrder).split(",")
        var value = String(index)
        var current = order.indexOf(value)
        if (current === order.length - 1) return
        if (current >= 0) order.splice(current, 1)
        order.push(value)
        widgetsSettings.builtInWidgetOrder = order.join(",")
        widgetsSettings.sync()
    }

    function builtInWidgetScale(index) {
        var scale = Number(widgetsSettings[builtInWidgetName(index) + "SizeScale"])
        return isFinite(scale) && scale > 0 ? scale : 1
    }

    function builtInWidgetGridColumnCount() {
        var availableWidth = Math.max(0, widgetsFlow.width - mainView.innerSpacing * 2)
        var minimumColumnWidth = widgetGridSize * 4
        return availableWidth >= minimumColumnWidth * 2 + widgetsFlow.spacing ? 2 : 1
    }

    function builtInWidgetGridMaximumSide() {
        var columns = builtInWidgetGridColumnCount()
        var availableWidth = Math.max(0, widgetsFlow.width - mainView.innerSpacing * 2)
        var columnWidth = (availableWidth - widgetsFlow.spacing * (columns - 1)) / columns
        var maximumRows = Math.ceil(4 / columns)
        var availableHeight = Math.max(0, builtInWidgetGridSafeMaxY() -
                                       builtInWidgetGridSafeMinY())
        var rowHeight = (availableHeight -
                         widgetsFlow.spacing * (maximumRows - 1)) / maximumRows
        return Math.max(1, Math.min(columnWidth, rowHeight))
    }

    function builtInWidgetBaseSideLength() {
        return Math.min(180, builtInWidgetGridMaximumSide())
    }

    function builtInWidgetSide(index) {
        var maximumSide = Math.max(1, Math.min(
                builtInWidgetSafeMaxY() - widgetHeaderSafeMinY(),
                widgetsFlow.width - mainView.innerSpacing * 2))
        var requestedSide = Math.min(widgetsFlow.sideLength * builtInWidgetScale(index),
                                     maximumSide)
        var snappedSide = Math.floor(requestedSide / widgetGridSize) * widgetGridSize
        return Math.max(Math.min(widgetGridSize * 4, maximumSide), snappedSide)
    }

    function widgetHeaderSafeMinY() {
        return Math.ceil(phoneWidgetsPlaceholderTop + widgetHeaderClearance)
    }

    function builtInWidgetSafeMaxY() {
        if (compactWidgetLayout) {
            return Math.max(widgetHeaderSafeMinY(),
                            widgetSafeBottomY() - phoneAndroidWidgetSpacing)
        }
        return Math.max(widgetHeaderSafeMinY(), widgetSafeBottomY())
    }

    function builtInWidgetGridSafeMinY() {
        return Math.ceil(widgetHeaderSafeMinY() / widgetGridSize) * widgetGridSize
    }

    function builtInWidgetGridSafeMaxY() {
        return Math.floor(builtInWidgetSafeMaxY() / widgetGridSize) * widgetGridSize
    }

    function builtInWidgetX(index, side) {
        var minimum = mainView.innerSpacing
        var maximum = Math.max(minimum, widgetsFlow.width - side - mainView.innerSpacing)
        var name = builtInWidgetName(index)
        var ratio = Number(widgetsSettings[name + "XRatio"])
        var localX
        if (isFinite(ratio) && ratio >= 0)
            localX = minimum + Math.max(0, Math.min(ratio, 1)) * (maximum - minimum)
        else {
            var columns = builtInWidgetGridColumnCount()
            var column = builtInWidgetVisibleOrder(index) % columns
            var rightColumnWidth = builtInWidgetGridColumnWidth(0)
            var leftColumnWidth = columns > 1
                    ? builtInWidgetGridColumnWidth(1) : 0
            var groupWidth = rightColumnWidth +
                    (leftColumnWidth > 0 ? widgetsFlow.spacing + leftColumnWidth : 0)
            var availableWidth = widgetsFlow.width - minimum * 2
            var groupStart = minimum + Math.max(0, availableWidth - groupWidth)
            if (leftColumnWidth > 0)
                localX = column === 0
                        ? groupStart + leftColumnWidth + widgetsFlow.spacing +
                          rightColumnWidth - side
                        : groupStart + leftColumnWidth - side
            else
                localX = groupStart + rightColumnWidth - side
        }
        var parentOriginX = widgetsFlow.mapToItem(springBoard, 0, 0).x
        return snapWidgetCoordinate(parentOriginX + localX,
                                    parentOriginX + minimum,
                                    parentOriginX + maximum) - parentOriginX
    }

    function builtInWidgetY(index, side) {
        var minimum = builtInWidgetGridStartY()
        var maximum = Math.max(minimum, builtInWidgetSafeMaxY() - side)
        var name = builtInWidgetName(index)
        var ratio = Number(widgetsSettings[name + "YRatio"])
        var localY
        if (isFinite(ratio) && ratio >= 0)
            localY = minimum + Math.max(0, Math.min(ratio, 1)) * (maximum - minimum)
        else {
            var columns = builtInWidgetGridColumnCount()
            var row = Math.floor(builtInWidgetVisibleOrder(index) / columns)
            localY = builtInWidgetGridSafeMinY() +
                    builtInWidgetGridRowOffset(row)
        }
        var parentOriginY = widgetsFlow.mapToItem(springBoard, 0, 0).y
        return snapWidgetCoordinate(parentOriginY + localY,
                                    parentOriginY + minimum,
                                    parentOriginY + maximum) - parentOriginY
    }

    function visibleBuiltInWidgetCount() {
        var count = 0
        if (widgetsSettings.weatherWgtIsVisible) count++
        if (widgetsSettings.clockWgtIsVisible) count++
        if (widgetsSettings.noteWgtIsVisible) count++
        if (widgetsSettings.dialerWgtIsVisible) count++
        return count
    }

    function builtInWidgetVisibleOrder(index) {
        var widgets = [widgetsSettings.weatherWgtIsVisible,
                       widgetsSettings.clockWgtIsVisible,
                       widgetsSettings.noteWgtIsVisible,
                       widgetsSettings.dialerWgtIsVisible]
        var order = 0
        for (var i = 0; i < index; i++) {
            if (widgets[i]) order++
        }
        return order
    }

    function builtInWidgetGridColumnWidth(column) {
        var columns = builtInWidgetGridColumnCount()
        var width = 0
        for (var i = 0; i < 4; i++) {
            if (builtInWidget(i).visible &&
                    builtInWidgetVisibleOrder(i) % columns === column)
                width = Math.max(width, builtInWidget(i).width)
        }
        return width
    }

    function builtInWidgetGridRowHeight(row) {
        var columns = builtInWidgetGridColumnCount()
        var height = 0
        for (var i = 0; i < 4; i++) {
            if (builtInWidget(i).visible &&
                    Math.floor(builtInWidgetVisibleOrder(i) / columns) === row)
                height = Math.max(height, builtInWidget(i).height)
        }
        return height
    }

    function builtInWidgetGridRowOffset(row) {
        var offset = 0
        for (var i = 0; i < row; i++)
            offset += builtInWidgetGridRowHeight(i) + widgetsFlow.spacing
        return offset
    }

    function builtInWidgetGridStartY() {
        return builtInWidgetGridSafeMinY()
    }

    function updateBuiltInWidgetBounds(index) {
        if (!springBoard || !widgetsFlow) return
        var widget = builtInWidget(index)
        var position = widget.mapToItem(springBoard, 0, 0)
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.builtInBounds", {
            "id": index,
            "x": Math.round(position.x),
            "y": Math.round(position.y),
            "width": Math.round(widget.width),
            "height": Math.round(widget.height),
            "visible": widget.visible && springboardPageActive &&
                       widgetsFlow.visible && !textFocus
        })
    }

    function updateAllBuiltInWidgetBounds() {
        for (var i = 0; i < 4; i++) updateBuiltInWidgetBounds(i)
    }

    function updateWidgetEditTouchArea() {
        if (!androidWidgetEditMode) return
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.editUiPassThroughBottom",
                                     {"y": widgetHeaderSafeMinY()})
    }

    function beginBuiltInWidgetGesture(index, mouse) {
        var widget = builtInWidget(index)
        promoteBuiltInWidget(index)
        var pointer = widget.mapToItem(springBoard, mouse.x, mouse.y)
        var origin = widget.mapToItem(springBoard, 0, 0)
        builtInGestureIndex = index
        builtInGestureStartX = origin.x
        builtInGestureStartY = origin.y
        builtInGestureStartSize = widget.width
        builtInGesturePointerX = pointer.x
        builtInGesturePointerY = pointer.y
        builtInGestureResizing = mouse.x >= widget.width - mainView.largeFontSize &&
                                 mouse.y >= widget.height - mainView.largeFontSize
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.builtInGesture",
                                     {"id": index, "active": true})
    }

    function updateBuiltInWidgetGesture(index, mouse) {
        if (builtInGestureIndex !== index) return
        var widget = builtInWidget(index)
        var pointer = widget.mapToItem(springBoard, mouse.x, mouse.y)
        var deltaX = pointer.x - builtInGesturePointerX
        var deltaY = pointer.y - builtInGesturePointerY
        var x = builtInGestureStartX
        var y = builtInGestureStartY
        var side = builtInGestureStartSize
        var minX = mainView.innerSpacing
        var maxX = springBoard.width - mainView.innerSpacing - side
        var minY = builtInWidgetGridStartY()
        var maxWidgetBottomY = builtInWidgetSafeMaxY()
        var maxY = Math.max(minY, maxWidgetBottomY - side)

        if (builtInGestureResizing) {
            var maximumSide = Math.max(1, Math.min(
                    springBoard.width - mainView.innerSpacing * 2,
                    maxWidgetBottomY - builtInGestureStartY))
            var minimumSide = Math.min(maximumSide, widgetGridSize * 4)
            side = snapWidgetExtent(builtInGestureStartX,
                                    builtInGestureStartSize + Math.max(deltaX, deltaY),
                                    minimumSide, maximumSide)
        } else {
            x = snapWidgetCoordinate(builtInGestureStartX + deltaX, minX, maxX)
            y = snapWidgetCoordinate(builtInGestureStartY + deltaY, minY, maxY)
        }
        saveBuiltInWidgetGeometry(index, x, y, side)
    }

    function saveBuiltInWidgetGeometry(index, globalX, globalY, side) {
        var name = builtInWidgetName(index)
        var origin = widgetsFlow.mapToItem(springBoard, 0, 0)
        var localX = globalX - origin.x
        var localY = globalY - origin.y
        var minimumX = mainView.innerSpacing
        var maximumX = Math.max(minimumX, widgetsFlow.width - side - mainView.innerSpacing)
        var minimumY = builtInWidgetGridStartY()
        var maximumY = Math.max(minimumY, builtInWidgetSafeMaxY() - side)
        widgetsSettings[name + "XRatio"] = maximumX > minimumX
                ? Math.max(0, Math.min(1, (localX - minimumX) / (maximumX - minimumX))) : 0
        widgetsSettings[name + "YRatio"] = maximumY > minimumY
                ? Math.max(0, Math.min(1, (localY - minimumY) / (maximumY - minimumY))) : 0
        widgetsSettings[name + "SizeScale"] = side / Math.max(1, widgetsFlow.sideLength)
    }

    function promoteCoveredBuiltInWidgets(coveringIndex) {
        var coveringWidget = builtInWidget(coveringIndex)
        if (!coveringWidget || !coveringWidget.visible) return

        var coveringOrigin = coveringWidget.mapToItem(springBoard, 0, 0)
        var coveringArea = coveringWidget.width * coveringWidget.height
        var coveredIndexes = []
        var coveringZ = builtInWidgetZ(coveringIndex)
        for (var index = 0; index < 4; index++) {
            if (index === coveringIndex) continue
            var candidate = builtInWidget(index)
            if (!candidate || !candidate.visible ||
                    candidate.width * candidate.height >= coveringArea ||
                    builtInWidgetZ(index) >= coveringZ) continue

            var candidateOrigin = candidate.mapToItem(springBoard, 0, 0)
            if (candidateOrigin.x >= coveringOrigin.x &&
                    candidateOrigin.y >= coveringOrigin.y &&
                    candidateOrigin.x + candidate.width <= coveringOrigin.x + coveringWidget.width &&
                    candidateOrigin.y + candidate.height <= coveringOrigin.y + coveringWidget.height) {
                coveredIndexes.push(index)
            }
        }

        coveredIndexes.sort(function(left, right) {
            return builtInWidgetZ(left) - builtInWidgetZ(right)
        })
        for (var covered = 0; covered < coveredIndexes.length; covered++)
            promoteBuiltInWidget(coveredIndexes[covered])
    }

    function finishBuiltInWidgetGesture() {
        if (builtInGestureIndex < 0) return
        var index = builtInGestureIndex
        var widget = builtInWidget(index)
        var origin = widget.mapToItem(springBoard, 0, 0)
        var layoutChanged = Math.abs(origin.x - builtInGestureStartX) > 0.5 ||
                Math.abs(origin.y - builtInGestureStartY) > 0.5 ||
                Math.abs(widget.width - builtInGestureStartSize) > 0.5
        if (layoutChanged) promoteCoveredBuiltInWidgets(index)
        widgetsSettings.sync()
        updateBuiltInWidgetBounds(index)
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.builtInGesture",
                                     {"id": index, "active": false})
        builtInGestureIndex = -1
        builtInGestureResizing = false
    }

    function activateBuiltInWidgetArrangement(index, point) {
        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.editMode",
                                     {"enabled": true})
        beginBuiltInWidgetGesture(index, point.position)
    }

    function compactWidgetContentHeight() {
        var contentBottomY = compactBuiltInWidgetsBottomLocal()
        var startY = phoneAndroidWidgetStartY()
        var bottomY = widgetSafeBottomY()
        var widgets = visibleAndroidWidgetInstances()
        for (var i = 0; i < widgets.length; i++) {
            var widget = widgets[i]
            var widgetHeight = widget.hasSavedLayout
                    ? Math.min(widget.height, Math.max(1, bottomY - startY))
                    : defaultAndroidWidgetHeight(i)
            var widgetY = widget.hasSavedLayout
                    ? Math.max(startY, Math.min(widget.y, bottomY - widgetHeight))
                    : defaultAndroidWidgetY(i, widgetHeight)
            contentBottomY = Math.max(contentBottomY,
                                      widgetY + widgetHeight - phoneWidgetsPlaceholderTop)
        }
        if (contentBottomY <= 0) return 0
        return Math.min(Math.max(0, bottomY - phoneWidgetsPlaceholderTop),
                        contentBottomY + mainView.innerSpacing)
    }

    function phoneAndroidWidgetStartY() {
        var builtInBottom = compactBuiltInWidgetsBottomLocal()
        var startY = phoneWidgetsPlaceholderTop + builtInBottom
        startY += builtInBottom > 0 ? phoneAndroidWidgetSpacing : widgetHeaderClearance
        return Math.max(widgetHeaderSafeMinY(),
                        Math.min(startY, widgetSafeBottomY()))
    }

    function phoneAndroidWidgetBottomY() {
        return widgetSafeBottomY()
    }

    function compactBuiltInWidgetsBottomLocal() {
        var bottom = 0
        var widgets = [weatherWidget, clockWidget, noteWidget, dialWidget]
        for (var i = 0; i < widgets.length; i++) {
            if (!widgets[i].visible) continue
            bottom = Math.max(bottom, builtInWidgetY(i, widgets[i].width) +
                              widgets[i].height - phoneWidgetsPlaceholderTop)
        }
        return bottom
    }

    function compactAndroidWidgetColumnCount() {
        var widgets = visibleAndroidWidgetInstances()
        if (widgets.length < 2) return 1
        var cellWidth = (springBoard.width - phoneAndroidWidgetMargin * 2 -
                         phoneAndroidWidgetSpacing) / 2
        if (cellWidth <= 0) return 1
        for (var i = 0; i < widgets.length; i++) {
            if (widgets[i].minWidth > cellWidth) return 1
        }
        return 2
    }

    function visibleAndroidWidgetInstances() {
        return androidWidgetInstances.filter(function(widget) {
            return widget.visible !== false
        })
    }

    function defaultAndroidWidgetHeight(index) {
        var widgets = visibleAndroidWidgetInstances()
        var widget = widgets[index]
        if (compactWidgetLayout) {
            var columns = compactAndroidWidgetColumnCount()
            var rows = Math.ceil(widgets.length / columns)
            var row = Math.floor(index / columns)
            var availableHeight = (phoneAndroidWidgetBottomY() - phoneAndroidWidgetStartY() -
                    phoneAndroidWidgetSpacing * (rows - 1)) / rows
            var rowHeight = 120
            for (var column = 0; column < columns; column++) {
                var rowIndex = row * columns + column
                if (rowIndex < widgets.length)
                    rowHeight = Math.max(rowHeight, widgets[rowIndex].minHeight)
            }
            return Math.max(1, Math.min(availableHeight, rowHeight))
        }
        var availableHeight = Math.max(1, widgetSafeBottomY() -
                                       widgetHeaderSafeMinY())
        return Math.min(availableHeight, Math.max(120, widget.minHeight))
    }

    function defaultAndroidWidgetWidth(index) {
        if (compactWidgetLayout) {
            var columns = compactAndroidWidgetColumnCount()
            var availableWidth = springBoard.width - phoneAndroidWidgetMargin * 2 -
                    phoneAndroidWidgetSpacing * (columns - 1)
            return Math.max(1, availableWidth / columns)
        }
        var columns = 2
        var availableWidth = (springBoard.width - mainView.innerSpacing * (columns + 1)) / columns
        var widget = visibleAndroidWidgetInstances()[index]
        var preferredWidth = availableWidth * 0.9
        return Math.min(availableWidth, Math.max(Math.min(widget.minWidth, availableWidth),
                                                 preferredWidth))
    }

    function defaultAndroidWidgetX(index, width) {
        if (compactWidgetLayout) {
            var columns = compactAndroidWidgetColumnCount()
            return phoneAndroidWidgetMargin + (index % columns) *
                    (width + phoneAndroidWidgetSpacing)
        }
        var columns = 2
        var column = index % columns
        return column === 0 ? springBoard.width - mainView.innerSpacing - width
                            : mainView.innerSpacing
    }

    function defaultAndroidWidgetY(index, height) {
        if (compactWidgetLayout) {
            var phoneY = phoneAndroidWidgetStartY()
            var columns = compactAndroidWidgetColumnCount()
            var row = Math.floor(index / columns)
            for (var previousRow = 0; previousRow < row; previousRow++)
                phoneY += defaultAndroidWidgetHeight(previousRow * columns) +
                        phoneAndroidWidgetSpacing
            return Math.max(phoneAndroidWidgetStartY(),
                            Math.min(phoneY, phoneAndroidWidgetBottomY() - height))
        }
        var columns = 2
        var row = Math.floor(index / columns)
        var offset = 0
        var widgets = visibleAndroidWidgetInstances()
        for (var rowIndex = 0; rowIndex < row; rowIndex++) {
            var rowHeight = 120
            for (var column = 0; column < columns; column++) {
                var widgetIndex = rowIndex * columns + column
                if (widgetIndex < widgets.length)
                    rowHeight = Math.max(rowHeight, defaultAndroidWidgetHeight(widgetIndex))
            }
            offset += rowHeight + mainView.innerSpacing
        }
        var minimumY = widgetHeaderSafeMinY()
        return Math.min(Math.max(minimumY, minimumY + offset),
                        Math.max(minimumY, widgetSafeBottomY() - height))
    }

    function addPlugin(pluginSource, pluginId) {
        console.debug("Springboard | Plugin " + pluginId + " source length: " + pluginSource.length)
        //console.debug("Springboard | Plugin " + pluginId + " source: " + pluginSource)
        try {
            var qmlObject = Qt.createQmlObject(pluginSource, springBoard, pluginId)
            console.debug("Springboard | Plugin " + qmlObject.metadata.id + " created")
            springBoard.plugins.push(qmlObject)
        } catch (error) {
            console.debug("Springboard | Error loading QML : ")
            for (var i = 0; i < error.qmlErrors.length; i++) {
                console.debug("Springboard | lineNumber: " + error.qmlErrors[i].lineNumber)
                console.debug("Springboard | columnNumber: " + error.qmlErrors[i].columnNumber)
                console.debug("Springboard | fileName: " + error.qmlErrors[i].fileName)
                console.debug("Springboard | message: " + error.qmlErrors[i].message)
            }
        }
    }

    function removePlugin(pluginId) {
        console.debug("Springboard | Will remove pluding " + pluginId)
        springBoard.plugins = springBoard.plugins.filter(el => el.metadata.id !== pluginId)
    }

    ListView {
        id: listView
        anchors.fill: parent
        headerPositioning: mainView.backgroundOpacity === 1.0 ? ListView.OverlayHeader : ListView.InlineHeader

        onMovementEnded: {
             if (contentY < -80 && mainView.useOneHandedOperation) {
                console.debug("Springboard | Trigger: Pull > 80px (ContentY: " + contentY + ")")

                if (textInputArea) {
                    Qt.callLater(function() {
                        if (textInputArea.activeFocus) {
                            textInputArea.focus = false
                            Qt.inputMethod.hide()
                            console.debug("Springboard | Hide keyboard")
                        } else {
                            textInputArea.forceActiveFocus()
                            Qt.inputMethod.show()
                            console.debug("Springboard | Show keyboard")
                        }
                    })
                }
            }
        }

        header: Column {
            id: springboardHeader
            width: parent.width
            z: 2

            Binding {
                target: springBoard
                property: "phoneWidgetsPlaceholderTop"
                value: springboardHeader.contentBottomY()
            }

            function contentBottomY() {
                var headerItems = [headline, springboardInputRow, widgetHeaderDivider]
                var bottom = 0
                for (var i = 0; i < headerItems.length; i++) {
                    var item = headerItems[i]
                    var position = item.mapToItem(springboardHeader, 0, 0)
                    bottom = Math.max(bottom, position.y + item.height)
                }
                return Math.max(0, listView.mapToItem(springBoard, 0, 0).y + bottom)
            }

            Label {
                id: headline
                topPadding: mainView.pageTitleTopPadding
                x: mainView.innerSpacing
                text: qsTr("Springboard")
                width: parent.width
                font.pointSize: mainView.headerFontSize
                font.weight: Font.Black

                background: Rectangle {
                    color: mainView.backgroundOpacity === 1.0 ? mainView.backgroundColor : "transparent"
                    border.color: "transparent"
                }

                Binding {
                    target: springBoard
                    property: "headline"
                    value: headline
                }
            }

            Item {
                id: springboardInputRow
                width: parent.width
                height: Math.max(flickable.height,
                                 Math.max(deleteButton.visible ? deleteButton.implicitHeight : 0,
                                          Math.max(widgetEditHelpText.implicitHeight,
                                                   widgetEditHelpText.contentHeight)))
                clip: true

                Flickable {
                    id: flickable
                    width: parent.width - mainView.innerSpacing * 2
                    visible: !springBoard.androidWidgetEditMode
                    height: Math.min(contentHeight, 200)
                    contentWidth: width
                    contentHeight: textArea.implicitHeight
                    clip: true
                    flickableDirection: Flickable.VerticalFlick

                    TextArea.flickable: TextArea {
                        id: textArea
                        topPadding: mainView.pageSearchVerticalPadding
                        bottomPadding: mainView.pageSearchVerticalPadding
                        leftPadding: 0.0
                        rightPadding: mainView.innerSpacing
                        x: mainView.innerSpacing
                        width: parent.width
                        placeholderText: qsTr("Type anything")
                        color: mainView.fontColor
                        placeholderTextColor: "darkgrey"
                        font.pointSize: mainView.largeFontSize
                        wrapMode: Text.WordWrap
                        inputMethodHints: Qt.ImhNoPredictiveText
                        background: Rectangle {
                            color: mainView.backgroundOpacity === 1.0
                                   ? mainView.backgroundColor : "transparent"
                            border.color: "transparent"
                        }

                        onActiveFocusChanged: {
                            headline.color = textArea.activeFocus ? "grey" : mainView.fontColor
                        }

                        Binding { target: springBoard; property: "textInput"; value: textArea.text }
                        Binding { target: springBoard; property: "textFocus"; value: activeFocus }
                        Binding { target: springBoard; property: "textInputArea"; value: textArea }
                    }

                    ScrollBar.vertical: ScrollBar {}
                }

                Label {
                    id: widgetEditHelpText
                    x: mainView.innerSpacing
                    width: parent.width - mainView.innerSpacing * 2
                    height: springBoard.androidWidgetEditMode ? contentHeight : parent.height
                    text: qsTr("Hold a widget to place it. Drag a widget to move it, or drag its lower corner to resize it. Tap empty space to finish arranging.")
                    color: mainView.fontColor
                    opacity: 0.8
                    wrapMode: Text.WordWrap
                    verticalAlignment: Text.AlignVCenter
                    font.pointSize: mainView.smallFontSize
                    visible: springBoard.androidWidgetEditMode
                }

                Button {
                    id: deleteButton
                    anchors.top: flickable.top
                    anchors.right: parent.right
                    text: "<font color='#808080'>×</font>"
                    font.pointSize: mainView.largeFontSize * 2
                    flat: true
                    visible: textArea.preeditText !== "" || textArea.text !== ""
                    onClicked: { textArea.text = ""; textArea.focus = false }
                }
            }

            Rectangle {
                id: widgetHeaderDivider
                width: parent.width
                height: 1.1
                color: mainView.backgroundOpacity === 1.0 ? Universal.background : "transparent"
                border.color: "transparent"
            }

            Item {
                id: phoneWidgetsPlaceholder
                width: parent.width
                height: springBoard.compactWidgetLayout &&
                        springBoard.textInput.trim().length === 0
                        ? Math.min(springBoard.compactWidgetContentHeight(),
                                   Math.max(0, springBoard.phoneAndroidWidgetBottomY() -
                                                springBoard.phoneWidgetsPlaceholderTop))
                        : 0
                clip: true
            }
        }

        model: ListModel {
            id: listModel

            property int indexOfFirstSuggestion: -1
            property int indexOfFirstFunction: -1

            function checkContacts(contact) {
                var fullName = contact["name"].replace(/\s/g, "_")
                return textInput.indexOf(fullName) == 1
            }

            function validateSelectedObject() {
                if (selectedObj === undefined) {
                    console.log("Try to guess contact")
                    var i = textInput.indexOf(" ")
                    var contacts = mainView.getContacts().filter(checkContacts)

                    if (contacts.length === 1) {
                        console.log("Springboard | Found contact")
                        selectedObj = contacts[0]
                    }
                }
            }

            function phoneNumberForContact() {
                validateSelectedObject()
                var phoneNumber = -1

                if (selectedObj !== undefined) {
                    // todo: offer selection of phone numbers
                    if (selectedObj["phone.mobile"] !== undefined && selectedObj["phone.mobile"].length > 0) {
                        phoneNumber = selectedObj["phone.mobile"]
                    } else if (selectedObj["phone.home"] !== undefined && selectedObj["phone.home"].length > 0) {
                        phoneNumber = selectedObj["phone.home"]
                    } else if (selectedObj["phone.work"] !== undefined && selectedObj["phone.work"].length > 0) {
                        phoneNumber = selectedObj["phone.work"]
                    } else if (selectedObj["phone.other"] !== undefined && selectedObj["phone.other"].length > 0) {
                        phoneNumber = selectedObj["phone.other"]
                    } else {
                        mainView.showToast(qsTr("Sorry. I couldn't find a phone number for this contact"))
                    }
                } else {
                    mainView.showToast(qsTr("Sorry. I couldn't identify the contact"))
                }

                return phoneNumber
            }

            function emailAddressForContact() {
                validateSelectedObject()
                var emailAddress
                if (selectedObj) {
                    console.log("Springboard | Contact " + selectedObj["id"] + " " + selectedObj["name"])
                    // todo: offer selection of email address
                    if (selectedObj["email.home"] !== undefined && selectedObj["email.home"].length > 0) {
                        emailAddress = selectedObj["email.home"]
                    } else if (selectedObj["email.work"] !== undefined && selectedObj["email.work"].length > 0) {
                        emailAddress = selectedObj["email.work"]
                    } else if (selectedObj["email.mobile"] !== undefined && selectedObj["email.mobile"].length > 0) {
                        emailAddress = selectedObj["email.mobile"]
                    } else if (selectedObj["email.other"] !== undefined && selectedObj["email.other"].length > 0) {
                        emailAddress = selectedObj["email.other"]
                    }
                } else {
                    mainView.showToast(qsTr("Sorry. I couldn't identify the contact"))
                }

                return emailAddress
            }

            function parseAndSendEmail(recipient) {
                var idx = textInput.search(/\s/)
                var message = textInput.substring(idx+1, textInput.length).trim()
                idx = message.indexOf("\n")
                if (idx > -1) {
                    var subject = message.substring(0, idx)
                    var body = message.substring(idx+1, message.length)
                    message = "mailto:" + recipient + "?subject=" + encodeURIComponent(subject) + "&body=" + encodeURIComponent(body)
                } else {
                    body = message.substring(idx+1, message.length)
                    message = "mailto:" + recipient + "?body=" + encodeURIComponent(body)
                }
                console.log("Springboard | Will send email " + message)
                Qt.openUrlExternally(message)
                textInputArea.text = ""
            }

            function parseAndSaveEvent() {
                var d = new Date()

                if (eventRegex.test(textInput)) {
                    console.debug("Springboard | Inpus: " + textInput)
                    var matches = eventRegex.exec(textInput)
                    for (var i = 0; i < matches.length; i++) {
                        console.debug("Springboard | " + i + " group: " + matches[i])
                    }
                    var day = d.getDay()
                    var plannedDay = eventGlossar.indexOf(matches[0].toLowerCase())
                    var daysToAdd = plannedDay > day ? plannedDay - day : 7 - plannedDay
                    if (daysToAdd === 8) daysToAdd = 1
                    var eventDate = new Date()
                    eventDate.setDate(eventDate.getDate() + daysToAdd)
                    var year = eventDate.getFullYear()
                    var date = eventDate.getDate()
                    var month = eventDate.getMonth()
                    var beginhour = matches[1] !== undefined ? parseInt(matches[1].split(":")[0]) : -1
                    var beginMinute = beginhour > - 1 && matches[1].split(":")[1] !== undefined ? parseInt(matches[1].split(":")[1]) : 0
                    var endHour = matches[5] !== undefined ? parseInt(matches[5].split(":")[0]) : -1
                    var endMinute = beginhour > - 1 && matches[5].split(":")[1] !== undefined ? parseInt(matches[5].split(":")[1]) : 0
                    if (beginhour > -1 && endHour < 0) {
                        endHour = beginhour + 1
                        endMinute = beginMinute
                    }
                    if (matches[3] !== undefined && matches[3].toLowerCase === "pm") beginhour = beginhour + 12
                    if (matches[6] !== undefined && matches[6].toLowerCase === "pm") endHour = endHour + 12
                    var allDay = beginhour < 0
                    var title = matches[7] !== undefined ? matches[7].split("\n",2)[0]: ""
                    var description = matches[7] !== undefined && matches[7].split("\n",2)[1] !== undefined ? matches[7].split("\n",2)[1] : ""
                } else {
                    var pattern1 = /^(\d{1,2})\.(\d{1,2})\.(\d{2,4})?\s(\d{1,2}\:?\d{0,2})?\s?(am|pm|uhr)?(\s?-\s?)?(\d{1,2}\:?\d{0,2})?\s?(am|pm|uhr)?\s?(\S(.*\n?)*)/im
                    var pattern2 = /^(\d{2,4})\/(\d{1,2})\/(\d{1,2})?\s(\d{1,2}\:?\d{0,2})?\s?(am|pm|uhr)?(\s?-\s?)?(\d{1,2}\:?\d{0,2})?\s?(am|pm|uhr)?\s?(\S(.*\n?)*)/im
                    var pattern = pattern1.test(textInput) ? pattern1 : pattern2
                    matches = pattern.exec(textInput)
                    for (i = 0; i < matches.length; i++) {
                        console.debug("Springboard | " + i + " group: " + matches[i])
                    }
                    date = parseInt(matches[1])
                    month = parseInt(matches[2]) - 1
                    year = matches[3] === undefined ? d.getFullYear() : parseInt(matches[3])
                    if (year < 100) year = 2000 + year
                    beginhour = matches[4] !== undefined ? parseInt(matches[4].split(":")[0]) : -1
                    beginMinute = beginhour > - 1 && matches[4].split(":")[1] !== undefined ? parseInt(matches[4].split(":")[1]) : 0
                    if (matches[5] !== undefined && matches[5].toLowerCase() === "pm") beginhour = beginhour + 12
                    endHour = matches[7]  !== undefined ? parseInt(matches[7].split(":")[0]) : -1
                    endMinute = endHour > - 1 && matches[6].split(":")[1] !== undefined ? parseInt(matches[6].split(":")[1]) : 0
                    if (matches[8] !== undefined && matches[8].toLowerCase() === "pm") {
                        if (matches[5] === undefined) beginhour = beginhour + 12
                        endHour = endHour + 12
                    }
                    if (beginhour > -1 && endHour < 0) {
                        endHour = beginhour + 1
                        endMinute = beginMinute
                    }
                    allDay = beginhour < 0
                    title = matches[9] !== undefined ? matches[9].split("\n",2)[0] : ""
                    description = title.split("\n",2)[1] !== undefined ? title.split("\n",2)[1] : ""
                }

                if (!allDay) {
                    var beginTime = new Date(year, month, date, beginhour, beginMinute, 0 , 0)
                    console.log("Springboard | Start date: " + beginTime)
                    var endTime = new Date(year, month, date, endHour, endMinute, 0 , 0)
                    console.log("Springboard | End date: " + endTime)
                    AN.SystemDispatcher.dispatch("volla.launcher.createEventAction", {
                          "beginTime": beginTime.valueOf(), "endTime": endTime.valueOf(), "allDay": allDay,
                          "title": title, "description": description})
                } else {
                    AN.SystemDispatcher.dispatch("volla.launcher.createEventAction", {
                          "allDay": allDay, "title": title, "description": description})
                }
            }

            function parseAndSaveContact() {
                var matches = /([0-9a-zäüöA-Z-ÄÜÖß]+)\s?([0-9a-zäüöA-Z-ÄÜÖß]+)?\s(\+?[\d\s]+)\s?([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,63})?/.exec(textInput.trim())
                for (var i = 0; i < matches.length; i++) {
                    console.debug("Springboard | " + i + " group of contact: " + matches[i])
                }
                var firstName = matches[1]
                var lastName = matches[2] !== undefined ? matches[2] : ""
                var phoneNumber = matches[3]
                var email = matches[4] !== undefined ? matches[4] : ""
                var contact = { "name": firstName + " " + lastName, "phoneNumber" : phoneNumber }
                if (email.length > 0) contact.email = email
                if (/(^\+49)|(^01[5-7][1-9])/.test(phoneNumber)) contact.isMobile = true
                AN.SystemDispatcher.dispatch("volla.launcher.createContactAction", contact)
            }

            function textInputStartsWithPhoneNumber() {
                return /^\+?\d{4,}(\s\S+)?/.test(textInput)
            }

            function textInputStartWithEmailAddress() {
                return /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,63}\s\S+/.test(textInput)
            }

            function executeAction(actionValue, actionType, actionObj) {
                if (actionObj !== undefined) {
                    var octionObjId = actionObj.id !== undefined ? actionObj.id : actionObj.pluginId
                    console.log("SpringBoard | Execute selection " + actionValue + ": " + actionType + ": object " + octionObjId)
                } else {
                    console.log("SpringBoard | Execute selection " + actionValue + ": " + actionType)
                }

                switch (actionType) {
                    case mainView.actionType.MakeCall:
                        var phoneNumber = textInput
                        if (!textInputStartsWithPhoneNumber()) {
                            phoneNumber = phoneNumberForContact()
                        }
                        console.log("Springboard | Will call " + phoneNumber)
                        util.makeCall({"number": phoneNumber, "intent": "call"})
                        textInputArea.text = ""
                        break
                    case mainView.actionType.MakeCallToMobile:
                        if (selectedObj !== undefined) {
                            phoneNumber = selectedObj["phone.mobile"]
                            util.makeCall({"number": phoneNumber, "intent": "call"})
                            textInputArea.text = ""
                        } else {
                            mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.MakeCallToHome:
                        if (selectedObj !== undefined) {
                            phoneNumber = selectedObj["phone.home"]
                            util.makeCall({"number": phoneNumber, "intent": "call"})
                            textInputArea.text = ""
                        } else {
                            mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.MakeCallToWork:
                        if (selectedObj !== undefined) {
                            phoneNumber = selectedObj["phone.work"]
                            util.makeCall({"number": phoneNumber, "intent": "call"})
                            textInputArea.text = ""
                        } else {
                            mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.MakeCallToOther:
                        if (selectedObj !== undefined) {
                            phoneNumber = selectedObj["phone.other"]
                            util.makeCall({"number": phoneNumber, "intent": "call"})
                            textInputArea.text = ""
                        } else {
                            mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.SendSMS:
                        var idx = textInput.search(/\s/)
                        console.log("Springboard | Index: " + idx)
                        phoneNumber = textInput.substring(0,idx)
                        var message = textInput.substring(idx+1,textInput.length)
                        if (!textInputStartsWithPhoneNumber()) {
                            if (selectedObj !== undefined) {
                                phoneNumber = selectedObj["phone.mobile"]
                            } else {
                                mainView.showToast(qsTr("Sorry, no contact was selected"))
                                break
                            }
                        }
                        if (phoneNumber === -1) {
                            mainView.showToast(qsTr("Sorry, the mobile phone number is unknown"))
                        } else {
                            console.log("Springboard | Will send message " + message)
                            AN.SystemDispatcher.dispatch("volla.launcher.messageAction", {"number": phoneNumber, "text": message})
                        }
                        break
                    case mainView.actionType.SendEmail:
                        idx = textInput.search(/\s/)
                        var recipient = textInput.substring(0, idx)
                        console.log("Springboard | 2nd Index: " + idx)
                        console.log("Springboard | Recipient: " + recipient)
                        if (!textInputStartWithEmailAddress()) {
                            recipient = emailAddressForContact()
                        }
                        if (recipient !== null) {
                            parseAndSendEmail(recipient)
                        } else {
                            mainView.showToast(qsTr("Sorry. Contact has no email address"))
                        }
                        break
                    case mainView.actionType.SendEmailToHome:
                        if (selectedObj !== undefined) {
                           parseAndSendEmail(selectedObj["email.home"])
                        } else {
                           mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.SendEmailToWork:
                        if (selectedObj !== undefined) {
                           parseAndSendEmail(selectedObj["email.work"])
                        } else {
                           mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.SendEmailToOther:
                        if (selectedObj !== undefined) {
                           parseAndSendEmail(selectedObj["email.other"])
                        } else {
                           mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                    case mainView.actionType.SearchWeb:
                        message = encodeURIComponent(textInput)
                        console.log("Springboard | Will search for " + message)

                        settings.sync()

                        switch (mainView.getSearchMode()) {
                        case mainView.searchMode.StartPage:
                            Qt.openUrlExternally("https://startpage.com/sp/search?query=" + message + "&segment=startpage.volla")
                            break
                        case mainView.searchMode.MetaGer:
                            Qt.openUrlExternally("https://metager.de/meta/meta.ger3?eingabe=" + message + "&ref=hellovolla")
                            break
                        case mainView.searchMode.Brave:
                            Qt.openUrlExternally("https://search.brave.com/search?q=" + message)
                            break
                        case mainView.searchMode.Custom:
                            Qt.openUrlExternally(mainView.searchEngineUrl + message)
                            break
                        default:
                            Qt.openUrlExternally("https://duck.com?q=" + message)
                        }
                        textInputArea.text = ""
                        break
                    case mainView.actionType.OpenURL:
                        console.log("Springboard | Will open in browser " + textInput)
                        if (/^http/.test(textInput)) {
                            var url = textInput.trim()
                        } else {
                            url = "https://" + textInput.trim()
                        }
                        var success = Qt.openUrlExternally(url)
                        console.log("Springboard | Did open in browser: " + success)
                        textInputArea.text = ""
                        break
                    case mainView.actionType.AddFeed:
                        var feedUrl = textInput.trim()
                        if (!textInput.startsWith("http")) {
                            feedUrl = "https://" + feedUrl
                        }
                        textInputArea.text = ""
                        mainView.checkAndAddFeed(feedUrl)
                        break
                    case mainView.actionType.CreateNote:
                        console.log("Springboard | Will create note")
                        mainView.updateNote(undefined, textInput, false)
                        textInputArea.text = ""
                        mainView.showToast(qsTr("New note saved"))
                        break
                    case mainView.actionType.CreateEvent:
                        parseAndSaveEvent()
                        textInputArea.text = ""
                        mainView.showToast("Event added to calendar")
                        break
                    case mainView.actionType.CreateContact:
                        parseAndSaveContact()
                        textInputArea.text = ""
                        mainView.showToast(qsTr("New contact saved"))
                        break
                    case mainView.actionType.SendSignal:
                        idx = textInput.search(/\s/)
                        message = textInput.substring(idx+1, textInput.length)
                        var person = selectedObj["name"]
                        phoneNumber = selectedObj["phone.signal"]
                        AN.SystemDispatcher.dispatch(
                                    "volla.launcher.signalSendMessageAction", {"person" : person, "number": phoneNumber, "text": message})
                        //AN.SystemDispatcher.dispatch("volla.launcher.signalIntentAction", {"number": phoneNumber, "text": message})
                        textInputArea.text = ""
                        break
                    case mainView.actionType.OpenSignalContact:
                        phoneNumber = selectedObj["phone.signal"]
                        console.log("Springboard | Will show contact " + phoneNumber + " in Signal")
                        Qt.openUrlExternally("sgnl://signal.me/#p/" + phoneNumber)
                        textInputArea.text = ""
                        break
                    case mainView.actionType.ExecutePlugin:
                        console.log("Springboard | Will execute plugin " + actionObj.pluginId)
                        for (var i = 0; i < springBoard.plugins.length; i++) {
                            if (actionObj.pluginId === springBoard.plugins[i].metadata.id) {
                                if (selectedObj !== undefined) {
                                    springBoard.plugins[i].executeInput(textInput, actionObj.functionId, selectedObj.entity)
                                } else {
                                    springBoard.plugins[i].executeInput(textInput, actionObj.functionId)
                                }
                            }
                        }
                        textInputArea.text = ""
                        break
                    case mainView.actionType.SuggestPluginEntity:
                        console.log("Springboard | Will complete " + textInput.substring(0, textInput.lastIndexOf(" ")) + actionValue)
                        if (actionObj !== undefined && actionValue !== undefined) {
                            springBoard.selectedObj = actionObj
                            textInputArea.text = actionValue
                            textInputArea.cursorPosition = textInput.length
                            textInputArea.forceActiveFocus()
                        } else {
                            mainView.showToast(qsTr("An error occured") + ": " + actionValue + ", " + actionObj)
                            textInputArea.text = ""
                            textInputArea.forceActiveFocus()
                        }
                        break
                    case mainView.actionType.LiveContentPlugin:
                        if (actionObj.link !== undefined && actionObj.link.length > 0) {
                            console.debug("Springboard | Will open link '" + actionObj.link + "' of plugin " + actionObj.pluginId)
                            Qt.openUrlExternally(actionObj.link)
                        }
                        break
                    case mainView.actionType.SuggestContact:
                        console.log("Springboard | Will complete " + textInput.substring(0, textInput.lastIndexOf(" ")) + actionValue)
                        if (actionObj !== undefined && actionValue !== undefined) {
                            springBoard.selectedObj = JSON.parse(JSON.stringify(actionObj))
                            actionValue = "@" + actionValue.replace(/\s/g, "_")
                            textInputArea.text = textInput.substring(0, textInput.lastIndexOf(" ")) + actionValue + " "
                            textInputArea.cursorPosition = textInput.length
                            textInputArea.forceActiveFocus()
                        } else {
                            mainView.showToast(qsTr("An error occured")
                                               + ": " + actionValue + ", " + actionObj
                                               + ". " + qsTr("Please reset contacts and try again."))
                            textInputArea.text = ""
                            textInputArea.forceActiveFocus()
                        }
                        break
                    case mainView.actionType.CreateSpeedDial:
                        console.log("Springboard | Will create speed dial")
                        if (selectedObj !== undefined) {
                            if (selectedObj["phone.mobile"] !== undefined) phoneNumber = selectedObj["phone.mobile"]
                            else if (selectedObj["phone.work"] !== undefined) phoneNumber = selectedObj["phone.work"]
                            else if (selectedObj["phone.home"] !== undefined) phoneNumber = selectedObj["phone.home"]
                            else if (selectedObj["phone.other"] !== undefined) phoneNumber = selectedObj["phone.other"]
                            if (phoneNumber !== undefined && phoneNumber.length > 0) {
                                var shortcut = {"id": "tel:" + phoneNumber, "name": qsTr("Speed dial") + " " + selectedObj.name,  "activated": true}
                                mainView.updateAction(shortcut["id"], true, mainView.settingsAction.CREATE, shortcut )
                            }
                            textInputArea.text = ""
                        } else {
                            mainView.showToast(qsTr("Sorry, no contact was selected"))
                        }
                        break
                }
            }

            function update() {
                console.log("Springboard | update model for " + textInput);

                if (textInput.length < 1) {
                    console.debug("Springboard | Will clear property")
                    selectedObj = undefined
                    listModel.clear()
                } else {
                    springBoardWorker.sendMessage({
                        'selectedObj': springBoard.selectedObj, 'textInput': textInput,
                        'contacts': mainView.getContacts(), 'model': listModel, 'actionType': mainView.actionType,
                        'actionName': mainView.actionName, 'eventRegex': eventRegex
                    })
                }
            }

            function iteratePlugins(item, length){
                var counter = 0
                var pluginFunctions = new Array
                var autocompletions = new Array
                var liveContent = new Array

                for (var i = 0; i < length; i++) {
                    console.debug("Springboard | Execute plugin " + springBoard.plugins[i].metadata.id)
                    if (selectedObj !== undefined)
                        console.debug("Springboard | " + selectedObj.pluginId)
                    springBoard.plugins[i].processInput(springBoard.textInput, function (success, suggestions, pluginId) {
                        var result = suggestions;
                        if (success) {
                            for (var j = 0; j < result.length; j++) {
                                if (result[j].label === undefined || result[j].label.length > 1000) {
                                    console.warn("Springboard | Missing or too long label of plugin suggestion")
                                    console.debug("Springboard | Suggestion: " + result[j].label)
                                }
                                // plugin provides a function suggestion
                                if (result[j].functionId !== undefined) {
                                    pluginFunctions.push({
                                         "text": result[j].label,
                                         "action": mainView.actionType.ExecutePlugin,
                                         "actionObj": {"pluginId": pluginId, "functionId": result[j].functionId},
                                         "isFirstSuggestion": false
                                    })
                                // plugin provides an autocompletion and entity suggestion
                                } else if (result[j].object !== undefined) {
                                    autocompletions.push({
                                        "text": result[j].label,
                                        "action": mainView.actionType.SuggestPluginEntity,
                                        "actionObj": {'pluginId': pluginId, 'entity': result[j].object },
                                        "isFirstSuggestion": false
                                    })
                                // plugin provides live content
                                } else {
                                    liveContent.push({
                                        "text": result[j].label,
                                        "action": mainView.actionType.LiveContentPlugin,
                                        "actionObj": {"pluginId": pluginId, "link": result[j].link !== undefined ? result[j].link : ""},
                                        "isFirstSuggestion": false
                                    })
                                }
                            }
                            // group suggestions
                            if (counter++ === length -1) {
                                listModel.indexOfFirstSuggestion = listModel.indexOfFirstSuggestion + pluginFunctions.length + liveContent.length
                                listModel.indexOfFirstFunction = liveContent.length
                                console.debug("Springboard | listModel.indexOfFirstSuggestion" + listModel.indexOfFirstSuggestion )
                                for (i = 0; i < pluginFunctions.length; i++) {
                                    if (selectedObj === undefined || (selectedObj !== undefined && selectedObj.pluginId !== undefined
                                                                      && selectedObj.pluginId === pluginFunctions[i].actionObj.pluginId)) {
                                        console.debug("Springboard | Appending plugin function: " + pluginFunctions[i].actionObj.pluginId)
                                        listView.model.insert(0, pluginFunctions[i])
                                    }
                                }
                                for (i = 0; i < liveContent.length; i++) {
                                    if (selectedObj === undefined || (selectedObj !== undefined && selectedObj.pluginId !== undefined
                                            && selectedObj.pluginId === liveContent[i].actionObj.pluginId)) {
                                        console.debug("Springboard | Appending plugin live content: " + liveContent[i].actionObj.pluginId)
                                        listView.model.insert(0, liveContent[i])
                                    }
                                }
                                for (i = 0; i < autocompletions.length; i++) {
                                    console.debug("Springboard | Appending plugin suggestion: " + autocompletions[i].object)
                                    listView.model.append(autocompletions[i])
                                }
                            }
                        } else {
                            console.debug("Springboard | Plugin returned success false")
                        }
                    }, selectedObj !== undefined && selectedObj.pluginId !== undefined ? selectedObj : undefined)
                }
            }
        }

        currentIndex: -1 // otherwise currentItem will steal focus

        delegate: Rectangle {
            id: backgroundItem
            height: button.height
            width: parent.width
            color: model.action < 20000 ? "transparent" :
                                          model.action < 20029 || model.action > 20030 ? mainView.accentColor : "slategrey"

            Button {
                id: button
                width: parent.width - mainView.innerSpacing
                leftPadding: mainView.innerSpacing
                topPadding: model.index === 0 || model.index === listModel.indexOfFirstSuggestion
                            || model.index === listModel.indexOfFirstFunction ? mainView.innerSpacing : 0
                bottomPadding: model.index === listModel.count - 1 || model.index === listModel.indexOfFirstSuggestion - 1
                               ? mainView.innerSpacing : mainView.innerSpacing / 2
                anchors.top: parent.top
                text: styledText(model.text, textInput.substring(textInput.indexOf("@") === 0 ? 1 : 0, textInput.length))
                contentItem: Text {
                    text: button.text
                    elide: Text.ElideRight
                    font.pointSize: mainView.largeFontSize
                    color: model.action < 20000 ? Universal.foreground : mainView.accentTextColor
                    wrapMode: Text.WordWrap
                }
                background: Rectangle {
                    color: "transparent"
                }

                function styledText(fullText, highlightedText) {
                    if (fullText && highlightedText) {
                        console.log("Springboard | Will highlight '" + highlightedText + "' in '" + fullText + "'")
                        highlightedText = highlightedText.charAt(0).toUpperCase() + highlightedText.slice(1)
                        return fullText.replace(highlightedText, "<b>" + highlightedText + "</b>")
                    } else {
                        return fullText;
                    }
                }

                onClicked: {
                    console.log("Springboard | Menu item clicked")
                    console.debug("Springboard | Action: " + model.action + ", text: " + model.text + ", object: " + model.actionObj)
                    listModel.executeAction(model.text, model.action, listView.model.get(index).actionObj)
                }
            }
        }

        FileIO {
            id: myNote
            source: "myNote.txt"
            onError: {
                console.log(msg)
                mainView.showToast(msg)
            }
        }

        // @disable-check M300
        AN.Util {
            id: util
        }

        Connections {
            target: AN.SystemDispatcher
            onDispatched: {
                if (type === "volla.launcher.messageResponse") {
                    console.log("Springboard | onDispatched: " + type)
                    if (message["sent"]) {
                        textInputArea.text = ""
                    }
                } else if (type === "volla.launcher.runningAppsResponse") {
                    console.log("Springboard | onDispatched: " + message["apps"].length + " running apps received")
                    for (var i = 0; i < springBoard.appButtons.length; i++) {
                        var appButton = springBoard.appButtons[i]
                        appButton.destroy()
                    }
                    closeAppsButton.visible = false
                    springBoard.appButtons = new Array
                    for (i = 0; i < message["apps"].length; i++) {
                        var app = message["apps"][i]
                        console.log("Springboard | Will create app button " + app.package)
                        var component = Qt.createComponent("/AppButton.qml", appSwitcher)
                        var properties = { "app": app,
                                           "height": mainView.innerSpacing * 2,
                                           "width":  mainView.innerSpacing * 2,
                                           "iconSource": app.package in mainView.iconMap
                                                         ? Qt.resolvedUrl(mainView.iconMap[app.package])
                                                         : ("data:image/png;base64," + app.icon),
                                           "hasColoredIcon": mainView.useColoredIcons }
                        if (component.status !== Component.Ready) {
                            if (component.status === Component.Error)
                                console.debug("Springboard | Error: "+ component.errorString() );
                        }
                        var object = component.createObject(appSwitcher, properties)
                        appButtons.push(object)
                        closeAppsButton.visible = true
                    }
                } else if (type === "volla.launcher.recentCallResponse") {
                    if (message.calls.length > 0) {
                        console.log("Springboard | onDispatched: " + message.calls.length + " recent call(s)")
                        util.makeCall({"number": message.calls[0].number, "intent": "call"})
                    } else {
                        mainView.showToast(qsTr("There was no outgoing call in the last days."))
                    }
                }
            }
        }

        WorkerScript {
            id: springBoardWorker
            source: "scripts/springboard.mjs"

            onMessage: {
                console.log("Springboard | Main worker script finished")
                console.log("Springboard | Number of plugins: " + springBoard.plugins.length)

                listModel.indexOfFirstSuggestion = messageObject['indexOfFirstSuggestion']
                if (plugins.length > 0){
                    listModel.iteratePlugins(0, plugins.length)
                }
            }
        }
    }

    Item {
        id: widgetsFlow
        parent: springBoard
        visible: !springBoard.shortcutMenuOpen &&
                 springBoard.textInput.trim().length === 0
        enabled: true
        opacity: 1
        width: parent.width
        height: parent.height
        clip: false
        x: 0
        y: 0
        property real spacing: springBoard.widgetGridSize

        property double sideLength: springBoard.builtInWidgetBaseSideLength()

        Rectangle {
            id: weatherWidget
            color: mainView.backgroundOpacity === 1.0 ? Universal.background : "transparent"
            border.color: "grey"
            width: springBoard.builtInWidgetSide(0)
            height: width
            x: springBoard.builtInWidgetX(0, width)
            y: springBoard.builtInWidgetY(0, height)
            z: springBoard.builtInWidgetZ(0)
            visible: widgetsSettings.weatherWgtIsVisible
            property real contentScale: width / 180

            property string apiKey: "488297aabb1676640ac7fc10a6c5a2d1"
            property string city: weatherSettings.city
            property double longitude:  weatherSettings.longitude
            property double latitude: weatherSettings.latitude
            property bool isManuallyDefined: weatherSettings.isManuallyDefined

            PositionSource {
                id: src
                updateInterval: 60000
                active: true

                function roundNumber(num, dec) {
                  return Math.round(num * Math.pow(10, dec)) / Math.pow(10, dec)
                }

                onPositionChanged: {
                    var coord = src.position.coordinate
                    var newLongitude = roundNumber(coord.longitude, 3)
                    var newLatitude = roundNumber(coord.latitude, 3)
                    console.debug("Widget | Position changed")
                    console.debug("Widget | PositionSource isActive: " + src.active)
                    console.debug("Widget | Position isManuallyDefinded: " + weatherWidget.isManuallyDefined)
                    console.debug("Widget | isValid: " + coord.isValid)
                    console.debug("Widget | coord: " + coord.longitude + ", " + coord.latitude)
                    if (weatherWidget.visible && !weatherWidget.isManuallyDefined && coord.isValid &&
                        (Math.abs(mainView.longitude - newLongitude) >= 0.10 || Math.abs(mainView.latitude - newLatitude) >= 0.10)) {
                        console.debug("Widget | Will update weather")

                        weatherWidget.latitude = coord.latitude;
                        weatherWidget.longitude = coord.longitude;
                        console.debug("Widget | new ccord: " + newLongitude + ", " + newLatitude)
                        console.debug("Widget | old ccord: " + weatherWidget.longitude + ", " + weatherWidget.latitude)
                        if (!isNaN(newLongitude)) weatherWidget.longitude = newLongitude
                        if (!isNaN(newLatitude)) weatherWidget.latitude = newLatitude
                        weatherWidget.getLocation()
                        weatherWidget.getWeather()
                    }
                }

            }

            Column {
                width: parent.width
                padding: mainView.innerSpacing * 0.5

                Button {
                    id: cityName
                    flat: true

                    contentItem: Label {
                        color: Universal.foreground
                        font.pointSize: mainView.mediumFontSize * weatherWidget.contentScale
                        text: weatherWidget.city
                        elide: Text.ElideRight
                    }

                    onClicked: {
                        console.debug("Widget | Clicked")
                        locatioDialog.open()
                    }
                }

                Button {
                    flat: true
                    width: parent.width
                    contentItem: Column {
                        width: weatherWidget.width

                        Row {
                            id: weatherReport
                            width: parent.width

                            Image {
                                id: weatherImage
                                height: 60 * weatherWidget.contentScale
                                fillMode: Image.PreserveAspectFit
                            }
                            Text {
                                id: recentTemperature
                                height: 60 * weatherWidget.contentScale
                                color: Universal.foreground
                                font.pointSize: mainView.largeFontSize * weatherWidget.contentScale
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Text {
                            id: dayTemperatures
                            width: parent.width
                            topPadding: mainView.innerSpacing * 0.5
                            color: Universal.foreground
                            font.pointSize: mainView.smallFontSize * weatherWidget.contentScale
                            opacity: 0.6
                        }
                    }

                    onClicked: {
                        console.debug("Widget | Will open website for weather report")
                        Qt.openUrlExternally("https://startpage.com/sp/search?query=" + qsTr("weather") + " " + weatherWidget.city + "&segment=startpage.volla")
                    }
                }
            }

            Dialog {
                 id: locatioDialog
                 title: qsTr("Set location")
                 standardButtons: Dialog.Ok | Dialog.Cancel
                 padding: mainView.innerSpacing
                 spacing: mainView.innerSpacing
                 width: 400
                 height: 400
                 anchors.centerIn: Overlay.overlay
                 onAboutToShow: AN.SystemDispatcher.dispatch(
                               "volla.launcher.androidWidget.modalVisibility",
                               {"id": "weather-location", "visible": true})
                 onClosed: AN.SystemDispatcher.dispatch(
                               "volla.launcher.androidWidget.modalVisibility",
                               {"id": "weather-location", "visible": false})

                 property string locationInput
                 property var geoRequest: new XMLHttpRequest()

                 onLocationInputChanged: {
                     locatioDialog.geoRequest.abort()
                     getGeoCodes(locationInput)
                 }

                 TextField {
                     id: locationField
                     width: parent.width
                     placeholderText: qsTr("Enter any location")
                     color: mainView.fontColor
                     background: Rectangle {
                         color: mainView.backgroundOpacity === 1.0 ? mainView.backgroundColor : "transparent"
                         border.color: "transparent"
                     }
                     Binding {
                         target: locatioDialog
                         property: "locationInput"
                         value: locationField.displayText.toLowerCase()
                     }
                 }

                 ListView {
                     id: locationList
                     anchors.topMargin: mainView.innerSpacing
                     anchors.top: locationField.bottom
                     width: parent.width
                     height: locatioDialog.height - locationField.height - 2 * locatioDialog.padding - locatioDialog.spacing

                     delegate: Button {
                         width: parent.width
                         flat: true
                         contentItem: Text {
                             text: model.city
                             color: mainView.fontColor
                             horizontalAlignment: Text.AlignLeft
                         }
                         onClicked: {
                             weatherWidget.city = model.city
                             weatherWidget.longitude = model.lon
                             weatherWidget.latitude = model.lat
                             weatherSettings.isManuallyDefined = true
                             weatherSettings.city = model.city
                             weatherSettings.longitude = model.lon
                             weatherSettings.latitude = model.lat
                             weatherSettings.sync()
                             console.debug("Widget | Setting saved: " + weatherSettings.city)
                             weatherWidget.getWeather()
                             locatioDialog.close()
                             locationModel.clear()
                         }
                     }

                     model: ListModel {
                         id: locationModel

                         function update(modelArr) {
                             console.debug("Widget | Update model: " + modelArr.length)

                             var filteredModelDict = new Object
                             var filteredModelItem
                             var modelItem
                             var found
                             var i

                             for (i = 0; i < modelArr.length; i++) {
                                 filteredModelDict[modelArr[i].city] = modelArr[i]
                             }

                             var existingItemDict = new Object
                             for (i = 0; i < count; ++i) {
                                 var modelItemName = get(i).city
                                 existingItemDict[modelItemName] = true
                             }

                             // remove items no longer in filtered set
                             i = 0
                             while (i < count) {
                                 modelItemName = get(i).city
                                 found = filteredModelDict.hasOwnProperty(modelItemName)
                                 if (!found) {
                                     console.log("Collections | Remove " + modelItemName)
                                     remove(i)
                                 } else {
                                     i++
                                 }
                             }

                             // add new items
                             for (modelItemName in filteredModelDict) {
                                 found = existingItemDict.hasOwnProperty(modelItemName)
                                 if (!found) {
                                     // for simplicity, just adding to end instead of corresponding position in original list
                                     filteredModelItem = filteredModelDict[modelItemName]
                                     console.log("Widget | Will append " + filteredModelItem.city)
                                     append(filteredModelDict[modelItemName])
                                 }
                             }
                         }
                     }
                 }

                 function getGeoCodes(city) {
                     console.debug("Widget | Will request cities: " + city)
                     var geoUrl = "https://api.openweathermap.org/geo/1.0/direct?q=" + city + "&limit=20&appid=" + weatherWidget.apiKey
                     geoRequest.onreadystatechange = function() {
                         if (geoRequest.readyState === XMLHttpRequest.DONE) {
                             console.debug("Widget | Geo location response: " + geoRequest.status)
                             if (geoRequest.status === 200) {
                                 var geoLocations = new Array
                                 var cities = JSON.parse(geoRequest.responseText)
                                 var locale = Qt.locale().name.split('_')[0]
                                 for (var i = 0; i < cities.length; i++) {
                                     city = cities[i].hasOwnProperty("local_names") ? cities[i]["local_names"][locale] : cities[i].name
                                     if (city === undefined) city = cities[i].name
                                     console.debug("Widget | City: " + city)
                                     var lat = cities[i].lat
                                     var lon = cities[i].lon
                                     geoLocations.push({"city": city, "lat": lat, "lon": lon})
                                 }
                                 locationModel.update(geoLocations)
                             } else {
                                 console.error("Widget | Error retrieving weather: ", cityRequest.status, cityRequest.statusText)
                                 locationModel.update(new Array)
                             }
                         }
                     }
                     geoRequest.open("GET", geoUrl)
                     geoRequest.send()
                 }
            }

            function getLocation() {
                console.debug("Widget | Will request city name for " + weatherWidget.latitude, weatherWidget.longitude)
                var cityUrl = "https://api.openweathermap.org/geo/1.0/reverse?lat="
                        + weatherWidget.latitude + "&lon=" + weatherWidget.longitude + "&appid=" + apiKey
                var cityRequest = new XMLHttpRequest()
                cityRequest.onreadystatechange = function() {
                    if (cityRequest.readyState === XMLHttpRequest.DONE) {
                        console.debug("Widget | Location response: " + cityRequest.status)
                        if (cityRequest.status === 200) {
                            var cities = JSON.parse(cityRequest.responseText)
                            console.debug("Widget | Raw: " + cityRequest.responseText)
                            var locale = Qt.locale().name.split('_')[0]
                            if (cities.length > 0) {
                                var city = cities[0].hasOwnProperty("local_names") ? cities[0]["local_names"][locale] : cities[0].name
                            }
                            console.debug("Widget | City: " + city)
                            if (city !== undefined) weatherWidget.city = city
                        } else {
                            console.error("Widget | Error retrieving location: ", cityRequest.status, cityRequest.statusText)
                        }
                    }
                }
                cityRequest.open("GET", cityUrl)
                cityRequest.send()
            }

            function getWeather() {
                console.debug("Widget | Will request weather")
                var weatherUrl = "https://api.openweathermap.org/data/2.5/weather?lat=" + weatherWidget.latitude
                        + "&lon=" + weatherWidget.longitude + "&units=metric&appid=" + apiKey
                console.debug("Widget | Servie URL " + weatherUrl)
                var weatherRequest = new XMLHttpRequest()
                weatherRequest.onreadystatechange = function() {
                    if (weatherRequest.readyState === XMLHttpRequest.DONE) {
                        console.debug("Widget | Weather response: " + weatherRequest.status)
                        if (weatherRequest.status === 200) {
                            var weather = JSON.parse(weatherRequest.responseText)
                            weatherImage.source = "https://openweathermap.org/img/wn/" + weather.weather[0].icon + "@2x.png"
                            recentTemperature.text = truncateToOneDecimal(weather.main.temp) + "°C"
                            dayTemperatures.text = truncateToOneDecimal(weather.main.temp_min) + "°C - " + truncateToOneDecimal(weather.main.temp_max) + "°C"
                        } else {
                            console.error("Widget | Error retrieving weather: ", weatherRequest.status, weatherRequest.statusText)
                        }
                    }
                }
                weatherRequest.open("GET", weatherUrl)
                weatherRequest.send()
            }

            function truncateToOneDecimal(val) {
                return val.toString().split(".")[0] + "." + val.toString().split(".")[1][0];
            }

            Timer {
                id: weather30MinuteTimer
                interval: 1800000  // 30 minutes in milliseconds (30 * 60 * 1000)
                repeat: weatherWidget.visible      // Set to true to repeat every 30 minutes
                running: weatherWidget.visible     // Start the timer immediately
                triggeredOnStart: true
                onTriggered: {
                    console.debug("Widget | Weather triggered")
                    weatherWidget.getWeather();  // Call the function to execute service
                }
            }

            Settings {
                id: weatherSettings
                property string city: "Remscheid"
                property double longitude: 7.1925
                property double latitude: 51.1798
                property bool isManuallyDefined: false

                Component.onCompleted: {
                    weatherWidget.isManuallyDefined = weatherSettings.isManuallyDefined
                    if (weatherSettings.isManuallyDefined && weatherWidget.city !== weatherSettings.city) {
                        console.debug("Widget | Settings. Update city property: " + weatherSettings.city)
                        weatherWidget.city = weatherSettings.city
                        weatherWidget.longitude = weatherSettings.longitude
                        weatherWidget.latitude = weatherSettings.latitude
                        weatherWidget.getWeather()
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: springBoard.androidWidgetEditMode
                z: 10
                onPressed: {
                    springBoard.beginBuiltInWidgetGesture(0, mouse)
                }
                onPositionChanged: springBoard.updateBuiltInWidgetGesture(0, mouse)
                onReleased: springBoard.finishBuiltInWidgetGesture()
                onCanceled: springBoard.finishBuiltInWidgetGesture()
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: "#ff321f"
                    border.width: 2
                    visible: springBoard.androidWidgetEditMode
                }
                Rectangle {
                    width: mainView.largeFontSize
                    height: width
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: "#ff321f"
                    visible: springBoard.androidWidgetEditMode
                }
            }

            TapHandler {
                onLongPressed: springBoard.activateBuiltInWidgetArrangement(0, point)
                onPointChanged: {
                    if (point.pressed && springBoard.androidWidgetEditMode &&
                            springBoard.builtInGestureIndex === 0)
                        springBoard.updateBuiltInWidgetGesture(0, point.position)
                }
                onPressedChanged: {
                    if (pressed && !springBoard.androidWidgetEditMode)
                        springBoard.promoteBuiltInWidget(0)
                    if (!pressed && springBoard.builtInGestureIndex === 0)
                        springBoard.finishBuiltInWidgetGesture()
                }
            }

            onXChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 0)
            onYChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 0)
            onWidthChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 0)
            onHeightChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 0)
            onVisibleChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 0)
        }

        Rectangle {
            id: clockWidget
            color: mainView.backgroundOpacity === 1.0 ? Universal.background : "transparent"
            border.color: "grey"
            width: springBoard.builtInWidgetSide(1)
            height: width
            x: springBoard.builtInWidgetX(1, width)
            y: springBoard.builtInWidgetY(1, height)
            z: springBoard.builtInWidgetZ(1)
            visible: widgetsSettings.clockWgtIsVisible

            // todo
            Clock {
                id: myClock
                width: parent.width
                height: parent.height
            }

            MouseArea {
                anchors.fill: parent
                enabled: springBoard.androidWidgetEditMode
                z: 10
                onPressed: {
                    springBoard.beginBuiltInWidgetGesture(1, mouse)
                }
                onPositionChanged: springBoard.updateBuiltInWidgetGesture(1, mouse)
                onReleased: springBoard.finishBuiltInWidgetGesture()
                onCanceled: springBoard.finishBuiltInWidgetGesture()
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: "#ff321f"
                    border.width: 2
                    visible: springBoard.androidWidgetEditMode
                }
                Rectangle {
                    width: mainView.largeFontSize
                    height: width
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: "#ff321f"
                    visible: springBoard.androidWidgetEditMode
                }
            }

            TapHandler {
                onLongPressed: springBoard.activateBuiltInWidgetArrangement(1, point)
                onPointChanged: {
                    if (point.pressed && springBoard.androidWidgetEditMode &&
                            springBoard.builtInGestureIndex === 1)
                        springBoard.updateBuiltInWidgetGesture(1, point.position)
                }
                onPressedChanged: {
                    if (pressed && !springBoard.androidWidgetEditMode)
                        springBoard.promoteBuiltInWidget(1)
                    if (!pressed && springBoard.builtInGestureIndex === 1)
                        springBoard.finishBuiltInWidgetGesture()
                }
            }

            onXChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 1)
            onYChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 1)
            onWidthChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 1)
            onHeightChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 1)
            onVisibleChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 1)
        }

        Rectangle {
            id: noteWidget
            color: mainView.backgroundOpacity === 1.0 ? Universal.background : "transparent"
            border.color: "grey"
            width: springBoard.builtInWidgetSide(2)
            height: width
            x: springBoard.builtInWidgetX(2, width)
            y: springBoard.builtInWidgetY(2, height)
            z: springBoard.builtInWidgetZ(2)
            visible: widgetsSettings.noteWgtIsVisible

            property var note

            Component.onCompleted: {
                var noteArr = mainView.getNotes()
                noteArr.sort(function(a, b) {
                    var sortPinned = Number(b.pinned) - Number(a.pinned)
                    if (sortPinned !== 0) {
                        return sortPinned
                    } else {
                        return b.date - a.date
                    }
                })
                if (noteArr.length > 0) {
                    noteWidget.note = noteArr[0]
                    console.debug("Widget | Note: " + noteWidget.note.content)
                }
            }

            Column {
                width: noteWidget.width
                padding: mainView.innerSpacing * 0.5 * noteWidget.contentScale

                Image {
                    id: notesIcon
                    width: 40 * noteWidget.contentScale
                    height: width
                    source: "icons/notes@4x.png"

                    ColorOverlay {
                        anchors.fill: notesIcon
                        source: notesIcon
                        color: Universal.foreground
                    }
                }

                Button {
                    id: noteButton
                    width: noteWidget.width - mainView.innerSpacing
                    height: noteWidget.height - notesIcon.height - mainView.innerSpacing
                    flat: true
                    highlighted: false

                    contentItem: Label {
                        id: noteLabel
                        anchors.fill: noteButton
                        padding: 4 * noteWidget.contentScale
                        font.pointSize: Math.max(mainView.smallFontSize,
                                                 mainView.mediumFontSize *
                                                 noteWidget.contentScale)
                        text: noteWidget.note !== undefined ? noteWidget.note.content : ""
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                    }

                    onClicked: {
                        console.log("Widget | Note clicked")
                        mainView.updateCollectionPage(mainView.collectionMode.Notes)
                        mainView.updateDetailPage(mainView.detailMode.Note, noteWidget.note.id, undefined,
                                                  noteWidget.note.date, noteWidget.note.content, noteWidget.note.pinned)
                    }
                }
            }

            property real contentScale: width / 180
            MouseArea {
                anchors.fill: parent
                enabled: springBoard.androidWidgetEditMode
                z: 10
                onPressed: {
                    springBoard.beginBuiltInWidgetGesture(2, mouse)
                }
                onPositionChanged: springBoard.updateBuiltInWidgetGesture(2, mouse)
                onReleased: springBoard.finishBuiltInWidgetGesture()
                onCanceled: springBoard.finishBuiltInWidgetGesture()
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: "#ff321f"
                    border.width: 2
                    visible: springBoard.androidWidgetEditMode
                }
                Rectangle {
                    width: mainView.largeFontSize
                    height: width
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: "#ff321f"
                    visible: springBoard.androidWidgetEditMode
                }
            }

            TapHandler {
                onLongPressed: springBoard.activateBuiltInWidgetArrangement(2, point)
                onPointChanged: {
                    if (point.pressed && springBoard.androidWidgetEditMode &&
                            springBoard.builtInGestureIndex === 2)
                        springBoard.updateBuiltInWidgetGesture(2, point.position)
                }
                onPressedChanged: {
                    if (pressed && !springBoard.androidWidgetEditMode)
                        springBoard.promoteBuiltInWidget(2)
                    if (!pressed && springBoard.builtInGestureIndex === 2)
                        springBoard.finishBuiltInWidgetGesture()
                }
            }

            onXChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 2)
            onYChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 2)
            onWidthChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 2)
            onHeightChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 2)
            onVisibleChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 2)
        }

        Rectangle {
            id: dialWidget
            color: mainView.backgroundOpacity === 1.0 ? Universal.background : "transparent"
            border.color: "grey"
            width: springBoard.builtInWidgetSide(3)
            height: width
            x: springBoard.builtInWidgetX(3, width)
            y: springBoard.builtInWidgetY(3, height)
            z: springBoard.builtInWidgetZ(3)
            visible: widgetsSettings.dialerWgtIsVisible

            GridView {
                id: dialerGrid

                width: dialWidget.width
                height: dialWidget.height
                cellWidth: dialWidget.width / 3
                cellHeight: dialWidget.height / 4

                model: ListModel {
                    id: dialerModel

                    function update() {
                        if (count === 0) {
                            var labels = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
                            for (var i = 0; i < labels.length; i++) {
                                append({"label": labels[i]})
                            }
                        }

                        console.debug("Springboard | Number of contacts: " + mainView.getContacts().length)
                        var favorits = mainView.getContacts().filter(function(contact) {
                            return (contact["starred"])
                        })

                        for (var i = 0; i < count; i++) {
                            var j = parseInt(get(i).label)
                            if (j !== NaN && favorits[j] !== undefined) {
                                console.debug("Springboard | Favorite: " + favorits[j].name)
                                var contact = favorits[j]
                                var phoneNumber = contact["phone.mobile"] !== undefined ? contact["phone.mobile"] :
                                                  contact["phone.home"] !== undefined ? contact["phone.home"] :
                                                  contact["phone.work"] !== undefined ? contact["phone.work"] :
                                                  contact["phone.other"] !== undefined ? contact["phone.other"] : undefined
                                if (phoneNumber !== undefined) {
                                    console.debug("Springboard | Favorite: phone number: " + phoneNumber)
                                    setProperty(i, "phone", phoneNumber)
                                } else {
                                    setProperty(i, "phone", undefined)
                                }
                            } else {
                                setProperty(i, "phone", undefined)
                            }
                        }

                    }
                }

                currentIndex: -1

                delegate: Button {
                    width: dialWidget.width / 3
                    height: dialWidget.height / 4
                    flat: true
                    text: model.label
                    font.pointSize: Math.max(mainView.smallFontSize,
                                             mainView.mediumFontSize *
                                             dialWidget.contentScale)
                    background: Rectangle {
                        visible: model.phone !== undefined
                        anchors.fill: parent
                        color: Universal.foreground
                        opacity: 0.2
                    }
                    onClicked: {
                        textInputArea.text = textInput.concat(model.label)
                    }
                    onPressAndHold: {
                        console.debug("Springboard | Will call " + model.phone)
                        if (model.phone !== undefined) {
                            util.makeCall({"number": model.phone, "intent": "call"})
                        }
                    }
                }

                Connections {
                   target: Qt.application
                   onStateChanged: {
                      if (Qt.application.state === Qt.ApplicationActive) {
                          dialerModel.update()
                      }
                   }
                }

                Component.onCompleted: {
                    var labels = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
                    for (var i = 0; i < labels.length; i++) {
                        dialerModel.append({"label": labels[i]})
                    }
                    dialerModel.update()
                }
            }

            property real contentScale: width / 180
            MouseArea {
                anchors.fill: parent
                enabled: springBoard.androidWidgetEditMode
                z: 10
                onPressed: {
                    springBoard.beginBuiltInWidgetGesture(3, mouse)
                }
                onPositionChanged: springBoard.updateBuiltInWidgetGesture(3, mouse)
                onReleased: springBoard.finishBuiltInWidgetGesture()
                onCanceled: springBoard.finishBuiltInWidgetGesture()
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: "#ff321f"
                    border.width: 2
                    visible: springBoard.androidWidgetEditMode
                }
                Rectangle {
                    width: mainView.largeFontSize
                    height: width
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: "#ff321f"
                    visible: springBoard.androidWidgetEditMode
                }
            }

            TapHandler {
                onLongPressed: springBoard.activateBuiltInWidgetArrangement(3, point)
                onPointChanged: {
                    if (point.pressed && springBoard.androidWidgetEditMode &&
                            springBoard.builtInGestureIndex === 3)
                        springBoard.updateBuiltInWidgetGesture(3, point.position)
                }
                onPressedChanged: {
                    if (pressed && !springBoard.androidWidgetEditMode)
                        springBoard.promoteBuiltInWidget(3)
                    if (!pressed && springBoard.builtInGestureIndex === 3)
                        springBoard.finishBuiltInWidgetGesture()
                }
            }

            onXChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 3)
            onYChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 3)
            onWidthChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 3)
            onHeightChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 3)
            onVisibleChanged: Qt.callLater(springBoard.updateBuiltInWidgetBounds, 3)
        }

        Settings {
            id: widgetsSettings
            property bool clockWgtIsVisible: mainView.isTablet ? true : false
            property bool weatherWgtIsVisible: mainView.isTablet ? true : false
            property bool noteWgtIsVisible: mainView.isTablet ? true : false
            property bool dialerWgtIsVisible: false
            property real weatherXRatio: -1
            property real weatherYRatio: -1
            property real weatherSizeScale: 1
            property real clockXRatio: -1
            property real clockYRatio: -1
            property real clockSizeScale: 1
            property real noteXRatio: -1
            property real noteYRatio: -1
            property real noteSizeScale: 1
            property real dialerXRatio: -1
            property real dialerYRatio: -1
            property real dialerSizeScale: 1
            property string builtInWidgetOrder: "0,1,2,3"

            onClockWgtIsVisibleChanged: {
                console.debug("Springborad | Clock widget visibility changed to " + clockWgtIsVisible)
            }

            onWeatherWgtIsVisibleChanged: {
                console.debug("Springborad | Weather widget visibility changed to " + weatherWgtIsVisible)
            }

            onNoteWgtIsVisibleChanged: {
                console.debug("Springborad | Note widget visibility changed to " + noteWgtIsVisible)
            }

            onDialerWgtIsVisibleChanged: {
                console.debug("Springborad | Dialer widget visibility changed to " + dialerWgtIsVisible)
            }
        }
    }

    Repeater {
        model: springBoard.visibleAndroidWidgetInstances()

        delegate: Item {
            id: androidWidgetSlot
            property real minX: springBoard.phoneAndroidWidgetMargin
            property real maxX: springBoard.width - springBoard.phoneAndroidWidgetMargin
            property real minY: springBoard.widgetHeaderSafeMinY()
            property real maxY: springBoard.widgetSafeBottomY()
            property real availableWidth: Math.max(1, maxX - minX)
            property real availableHeight: Math.max(1, maxY - minY)
            property real minimumWidth: Math.min(availableWidth,
                    Math.max(springBoard.widgetGridSize * 4,
                             modelData.minResizeWidth || modelData.minWidth))
            property real minimumHeight: Math.min(availableHeight,
                    Math.max(springBoard.widgetGridSize * 4,
                             modelData.minResizeHeight || modelData.minHeight))
            property real requestedWidth: modelData.hasSavedLayout
                   ? Math.min(modelData.width, maxX - minX)
                   : springBoard.defaultAndroidWidgetWidth(index)
            property real requestedHeight: modelData.hasSavedLayout
                    ? Math.min(modelData.height, Math.max(1, maxY - minY))
                    : springBoard.defaultAndroidWidgetHeight(index)
            width: springBoard.snapWidgetExtent(minX, requestedWidth,
                                                minimumWidth, availableWidth)
            height: springBoard.snapWidgetExtent(minY, requestedHeight,
                                                 minimumHeight, availableHeight)
            x: springBoard.snapWidgetCoordinate(modelData.hasSavedLayout
               ? Math.max(minX, Math.min(modelData.x, maxX - width))
               : springBoard.defaultAndroidWidgetX(index, width),
               minX, Math.max(minX, maxX - width))
            y: springBoard.snapWidgetCoordinate(modelData.hasSavedLayout
               ? Math.max(minY, Math.min(modelData.y, maxY - height))
               : springBoard.defaultAndroidWidgetY(index, height),
               minY, Math.max(minY, maxY - height))
            visible: modelData.visible !== false && maxY > minY

            function updateHostLayout() {
                AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.layout", {
                    "id": modelData.id,
                    "x": androidWidgetSlot.x,
                    "y": androidWidgetSlot.y,
                    "width": androidWidgetSlot.width,
                    "height": androidWidgetSlot.height,
                    "visible": androidWidgetSlot.visible,
                    "minX": androidWidgetSlot.minX,
                    "minY": androidWidgetSlot.minY,
                    "maxX": androidWidgetSlot.maxX,
                    "maxY": androidWidgetSlot.maxY,
                    "layoutMode": springBoard.androidWidgetLayoutMode
                })
            }

            Component.onCompleted: Qt.callLater(updateHostLayout)
            onXChanged: Qt.callLater(updateHostLayout)
            onYChanged: Qt.callLater(updateHostLayout)
            onWidthChanged: Qt.callLater(updateHostLayout)
            onHeightChanged: Qt.callLater(updateHostLayout)
            onVisibleChanged: Qt.callLater(updateHostLayout)
            onMinXChanged: Qt.callLater(updateHostLayout)
            onMaxXChanged: Qt.callLater(updateHostLayout)
            onMinYChanged: Qt.callLater(updateHostLayout)
            onMaxYChanged: Qt.callLater(updateHostLayout)
        }
    }

    MouseArea {
        id: shortcutMenu
        width: dotShortcut ? mainView.innerSpacing * 4 : mainView.innerSpacing * 3 // Screen.desktopAvailableWidth > 445 ? springBoard.menuWidth : springBoard.width
        height: dotShortcut ? mainView.innerSpacing * 4 : mainView.innerSpacing * 3 // shortcutColumn.height + dotShortcut ? mainView.innerSpacing * 4 : mainView.innerSpacing * 3
        anchors.bottom: parent.bottom
        anchors.right: mainView.useLeftHandedMenu ? undefined : parent.right
        anchors.left: mainView.useLeftHandedMenu ? parent.left : undefined
        anchors.rightMargin: mainView.useLeftHandedMenu ? undefined : (0 - mainView.outerSpacing)
        anchors.leftMargin: mainView.useLeftHandedMenu ? (0 - mainView.outerSpacing) : undefined

        preventStealing: true
        propagateComposedEvents: true
        enabled: !textInputArea.activeFocus && !defaultSuggestions

        property var selectedMenuItem: rootMenuButton

        onSelectedMenuItemChanged: {
            for (var i = 0; i < shortcutColumn.shortcutLabels.length; i++) {
                var shortcutLabel = shortcutColumn.shortcutLabels[i]
                shortcutLabel.font.bold = selectedMenuItem === shortcutLabel
                shortcutLabel.font.pointSize = selectedMenuItem === shortcutLabel ? mainView.largeFontSize * 1.2 : mainView.largeFontSize
            }

            if (selectedMenuItem !== rootMenuButton && mainView.useVibration) {
                AN.SystemDispatcher.dispatch("volla.launcher.vibrationAction", {"duration": mainView.vibrationDuration})
            }
        }

        onEntered: {
            console.log("Springboard | entered")

            width = Screen.desktopAvailableWidth > 445 ? springBoard.menuWidth : springBoard.width

            var rbPoint = mapFromItem(rootMenuButton, 0, 0)
            var touchY = dotShortcut ? rbPoint.y : rbPoint.y - rootMenuButton.height
            var touchHeight = dotShortcut ? rootMenuButton.height : rootMenuButton.height * 2
            if (mouseX > rbPoint.x && mouseX < rbPoint.x + rootMenuButton.width
                    && mouseY > touchY && mouseY < touchY + touchHeight) {
                console.log("Springboard | enable menu")
                updateShortcutMenuState(true)
            }
        }

        onExited: {
            console.log("Springboard | exited")
            if (shortcutFlickable.opacity > 0) {
                shortcutMenu.executeSelection()
                updateShortcutMenuState(false)
                selectedMenuItem = rootMenuButton
            }
        }

        onCanceled: {
            console.log("Springboard | cancelled")
            if (shortcutFlickable.opacity > 0) {
                updateShortcutMenuState(false)
                selectedMenuItem = rootMenuButton
           }
        }

        onPositionChanged: {
            if (shortcutFlickable.opacity > 0) {
                var selectedItem = rootMenuButton

                // Handle scrolling when finger moves near top or bottom
                var scrollSensitivity = mainView.largeFontSize
                var topThreshold = shortcutFlickable.y + scrollSensitivity * 2
                var bottomThreshold = shortcutFlickable.y + shortcutFlickable.height - scrollSensitivity * 2

                if (mouseY < topThreshold && shortcutFlickable.contentY > 0) {
                    // Scroll up
                    shortcutFlickable.contentY -= (topThreshold - mouseY) / 2
                } else if (mouseY > bottomThreshold && shortcutFlickable.contentY < shortcutFlickable.contentHeight - shortcutFlickable.height) {
                    // Scroll down
                    shortcutFlickable.contentY += (mouseY - bottomThreshold) / 2
                }

                for (var i = 0; i < shortcutColumn.shortcutLabels.length; i++) {
                    var shortcutLabel = shortcutColumn.shortcutLabels[i]
                    var lPoint = mapFromItem(shortcutLabel, 0, 0)
                    if (lPoint.y && mouseY < lPoint.y + shortcutLabel.height && mouseY > lPoint.y) {
                        selectedItem = shortcutLabel
                        break
                    }
                }

                if (selectedMenuItem !== selectedItem) {
                    console.log("Springboard | Update selected meneu item to " + selectedItem.text)
                    selectedMenuItem = selectedItem
                }
            }
        }

        function createShortcuts(shortcuts) {
            var leftDistance = mainView.innerSpacing * 4
            var componentWidth = Screen.width > 520 ? Screen.width * 0.6 - leftDistance : Screen.width - leftDistance
            for (var i = 0; i < shortcuts.length; i++) {
                if (shortcuts[i]["activated"]) {
                    var component = Qt.createComponent("/Shortcut.qml", shortcutColumn)
                    var properties = { "actionId": shortcuts[i]["id"],
                        "text": shortcuts[i]["name"],
                        "labelFontSize": mainView.largeFontSize,
                        "leftPadding": mainView.useLeftHandedMenu ? leftDistance / 2 : leftDistance,
                        "rightPadding": mainView.useLeftHandedMenu ? leftDistance : 0,
                        "bottomPadding": mainView.innerSpacing,
                        "width": componentWidth }
                    if (component.status !== Component.Ready) {
                        if (component.status === Component.Error)
                            console.debug("Springboard | Error: "+ component.errorString() )
                    }
                    var object = component.createObject(shortcutColumn, properties)
                    shortcutColumn.shortcutLabels.push(object)
                }
            }
        }

        function destroyShortcuts() {
            for (var i = 0; i < shortcutColumn.shortcutLabels.length; i++) {
                var shortcutLabel = shortcutColumn.shortcutLabels[i]
                shortcutLabel.destroy()
            }
            shortcutColumn.shortcutLabels = new Array
        }

        function updateShortcuts(actions) {
            destroyShortcuts()
            createShortcuts(actions)
        }

        function executeSelection() {
            console.log("Springboard | Action ID is " + selectedMenuItem.actionId)

            if (shortcutFlickable.opacity === 0.0 || selectedMenuItem.actionId === undefined) {
                return;
            }

            switch (selectedMenuItem.actionId) {
                case mainView.actionType.ShowContacts:
                    console.log("Springboard | Show people")
                    var collectionPage = Qt.createComponent("/Collections.qml", springBoard)
                    mainView.updateCollectionPage(mainView.collectionMode.People)
                    break
                case mainView.actionType.ShowThreads:
                    console.log("Springboard | Show threads")
                    collectionPage = Qt.createComponent("/Collections.qml", springBoard)
                    mainView.updateCollectionPage(mainView.collectionMode.Threads)
                    break
                case mainView.actionType.ShowNews:
                    console.log("Springboard | Show news")
                    collectionPage = Qt.createComponent("/Collections.qml", springBoard)
                    mainView.updateCollectionPage(mainView.collectionMode.News)
                    break
                case mainView.actionType.ShowGallery:
                    console.log("Springboard | Show gallery " + mainView.galleryApp)
                    AN.SystemDispatcher.dispatch("volla.launcher.runAppAction", {"appId": mainView.galleryApp})
                    break
                case mainView.actionType.ShowCalendar:
                    console.log("Springboard | Show agenda")
                    AN.SystemDispatcher.dispatch("volla.launcher.runAppAction", {"appId": mainView.calendarApp})
                    break
                case mainView.actionType.OpenCam:
                    console.log("Springboard | Show camera")
                    AN.SystemDispatcher.dispatch("volla.launcher.camAction", new Object)
                    break
                case mainView.actionType.ShowDialer:
                    console.log("Springboard | Show dialer")
                    AN.SystemDispatcher.dispatch("volla.launcher.dialerAction", {"app": mainView.phoneApp, "action": "dial"})
                    break
                case mainView.actionType.ShowNotes:
                    console.log("Springboard | Show notes")
                    //AN.SystemDispatcher.dispatch("volla.launcher.runAppAction", {"appId": mainView.notesApp})
                    mainView.updateCollectionPage(mainView.collectionMode.Notes)
                    break
                case mainView.actionType.CreateEvent:
                    console.log("Springboard | Create event")
                    AN.SystemDispatcher.dispatch("volla.launcher.createEventAction", {"title": qsTr("My event")})
                    break
                case mainView.actionType.Redial:
                    console.log("Springboard | Redial")
                    var callAge = 84000 * 2 // two days in milli seconds
                    AN.SystemDispatcher.dispatch("volla.launcher.recentCallAction", {"date": callAge})
                    break
                default:
                    console.log("Springboard | Open app or shortcut")
                    if (selectedMenuItem.actionId.startsWith("http")) {
                        // Workaround for web shortcuts
                        Qt.openUrlExternally(selectedMenuItem.actionId)
                    } else if (selectedMenuItem.actionId.startsWith("tel")) {
                        var phoneNumber = selectedMenuItem.actionId.split(":")[1]
                        util.makeCall({"number": phoneNumber, "intent": "call"})
                    } else {
                        var appDesctiptor = selectedMenuItem.actionId.split("|")
                        if (appDesctiptor.length === 1) {
                            AN.SystemDispatcher.dispatch("volla.launcher.runAppAction", {"appId": selectedMenuItem.actionId})
                        } else if (appDesctiptor.length === 2) {
                            AN.SystemDispatcher.dispatch("volla.launcher.launchShortcut", {"shortcutId": appDesctiptor[0],
                                                             "package": appDesctiptor[1]})
                        } else {
                            AN.SystemDispatcher.dispatch("volla.launcher.runAppAction", {"appId": appDesctiptor[0],
                                                             "class": appDesctiptor[1], "userHandle": appDesctiptor[2], "isCloned": true})
                        }
                    }
                    break
            }
        }

        Rectangle {
            id: shortcutBackground
            visible: true
            anchors.bottom: parent.bottom
            anchors.bottomMargin: roundedShortcutMenu ? mainView.innerSpacing * 2 : 0
            anchors.right: mainView.useLeftHandedMenu ? undefined : parent.right
            anchors.left: mainView.useLeftHandedMenu ? parent.left : undefined
            anchors.rightMargin: mainView.useLeftHandedMenu ? undefined : (roundedShortcutMenu ? mainView.innerSpacing * 2 : 0)
            anchors.leftMargin: mainView.useLeftHandedMenu ? (roundedShortcutMenu ? mainView.innerSpacing * 2 : 0) : undefined
            height: dotShortcut ? mainView.innerSpacing * 2 : mainView.innerSpacing
            width: dotShortcut ? mainView.innerSpacing * 2 : mainView.innerSpacing
            color: mainView.accentColor
            radius: roundedShortcutMenu ? rootMenuButton.width / 2 : 0

            property int duration: 150

            Behavior on width {
                NumberAnimation {
                    duration: shortcutBackground.duration
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: shortcutBackground.duration
                }
            }
        }

        Flickable {
            id: shortcutFlickable
            visible: true
            opacity: 0.0
            z: 1
            width: parent.width - mainView.innerSpacing * 2
            clip: true
            anchors.top: parent.top
            anchors.topMargin: roundedShortcutMenu ? mainView.innerSpacing * 2 : 0
            anchors.right: mainView.useLeftHandedMenu ? undefined : parent.right
            anchors.left: mainView.useLeftHandedMenu ? parent.left : undefined
            anchors.rightMargin: mainView.useLeftHandedMenu ? undefined : (roundedShortcutMenu ? mainView.innerSpacing * 2 : 0)
            anchors.leftMargin: mainView.useLeftHandedMenu ? (roundedShortcutMenu ? mainView.innerSpacing * 2 : 0) : undefined
            anchors.bottom: parent.bottom
            anchors.bottomMargin: roundedShortcutMenu ? mainView.innerSpacing * 2 : 0

            contentWidth: shortcutColumn.width
            contentHeight: shortcutColumn.height

            property double scrollBarOpacity: 0

            Column {
                id: shortcutColumn
                width: shortcutFlickable.width
                topPadding: mainView.innerSpacing
                rightPadding: mainView.innerSpacing
                leftPadding: mainView.innerSpacing
                bottomPadding: mainView.innerSpacing

                property int duration: 200
                property var shortcutLabels: new Array
                property var shortcutLabelheight: mainView.largeFontSize + mainView.innerSpacing + 8
            }

            ScrollBar.vertical: ScrollBar {
                id: scrollBar
                topPadding: roundedShortcutMenu ? mainView.innerSpacing : 0
                bottomPadding: roundedShortcutMenu ? mainView.innerSpacing : 0
                z: 1
                size: shortcutFlickable.height / shortcutFlickable.contentHeight
                position: shortcutFlickable.contentY / shortcutFlickable.contentHeight
                active: shortcutColumn.height
                        + (roundedShortcutMenu ? mainView.innerSpacing * 4 : 0)
                        > springBoard.height * 0.80
                width: 4
                opacity: shortcutFlickable.scrollBarOpacity
                contentItem: Rectangle {
                    width: 4
                    radius: 2
                    color: mainView.accentTextColor
                    opacity: shortcutFlickable.scrollBarOpacity
                }
                background: Rectangle {
                    width: 4
                    color: "transparent"
                }
            }
        }

        Rectangle {
            id: rootMenuButton
            visible: true
            z: 0
            height: dotShortcut ? mainView.innerSpacing * 2 : mainView.innerSpacing
            width: dotShortcut ? mainView.innerSpacing * 2 : mainView.innerSpacing
            color: mainView.accentColor
            radius: dotShortcut ? width * 0.5 : 0.0
            anchors.right: mainView.useLeftHandedMenu ? undefined : parent.right
            anchors.left: mainView.useLeftHandedMenu ? parent.left : undefined
            anchors.rightMargin: mainView.useLeftHandedMenu ? undefined : (dotShortcut ? mainView.innerSpacing * 2 : 0)
            anchors.leftMargin: mainView.useLeftHandedMenu ? (dotShortcut ? mainView.innerSpacing * 2 : 0) : undefined
            anchors.bottom: parent.bottom
            anchors.bottomMargin: dotShortcut ? mainView.innerSpacing * 2 : 0
        }
    }

    Column {
        id: appSwitcher
        x: mainView.useLeftHandedMenu ?
            (parent.width - (dotShortcut ? mainView.innerSpacing * 2 - mainView.outerSpacing : 0 - mainView.outerSpacing) - width) :
            (dotShortcut ? mainView.innerSpacing * 2 - mainView.outerSpacing : 0 - mainView.outerSpacing)
        anchors.bottom: closeAppsButton.top
        anchors.bottomMargin: mainView.innerSpacing
        spacing: mainView.innerSpacing
        visible: mainView.isTablet
    }

    Button {
        id: closeAppsButton
        x: mainView.useLeftHandedMenu ?
               (parent.width - (dotShortcut ? mainView.innerSpacing * 2 - mainView.outerSpacing : 0 - mainView.outerSpacing) - width) :
               (dotShortcut ? mainView.innerSpacing * 2 - mainView.outerSpacing : 0 - mainView.outerSpacing)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dotShortcut ? mainView.innerSpacing * 2 : 0
        width: mainView.innerSpacing * 2
        height: mainView.innerSpacing * 2
        visible: false
        flat: true
        background: Rectangle {
            color: "transparent"
            opacity: Universal.theme === Universal.Light ? 0.4 : 0.6
            radius: width * 0.5
            border.color: Universal.foreground
        }
        contentItem: Item {
            anchors.fill: parent
            Text {
                opacity: 1.0
                anchors.centerIn: parent
                text: qsTr("x")
                color: Universal.foreground
            }
        }
        onClicked: {
            console.log("Springboard | Close all apps")
            var openApps = new Array
            for (var i = 0; i < appButtons.length; i++) {
                openApps.push(appButtons[i].app.package)
            }
            AN.SystemDispatcher.dispatch("volla.launcher.closeAppsAction", {"packages": openApps})
            appSwitcher.visible = false;
            closeAppsButton.visible = false;
        }
    }
}
