import QtQuick 2.12
import QtQuick.Window 2.2
import QtQuick.Controls 2.5
import QtQuick.Controls.Universal 2.12
import QtGraphicalEffects 1.12
import Qt.labs.settings 1.0
import AndroidNative 1.0 as AN
import FileIO 1.0

Item {
    id: groupItem
    width: parent.width
    implicitHeight: groupColumn.height

    property string groupLabel
    property string groupKey
    property var launcher
    property bool isEmptyCustomGroup: false
    property var messageApp
    property string phoneApp
    property string textInput: ""

    property double innerSpacing
    property double componentSpacing
    property double labelPointSize
    property double headerPointSize
    property double backgroundOpacity
    property double desaturation: 1.0
    property int groupIndex: 0
    property int selectedGroupIndex: 0
    property int columnCount: Screen.desktopAvailableWidth < 521 ? 4 : Screen.desktopAvailableWidth > 800 ? 8 : 5

    property bool unreadMessages: false
    property bool newCalls: false
    property bool isHeaderVisible: groupIndex !== selectedGroupIndex || isEmptyCustomGroup
    property bool isHeader2Visible: groupIndex === selectedGroupIndex && groupIndex > 0 &&
                                    groupLabel.toLowerCase() && !isEmptyCustomGroup
    property bool isGridVisible: groupIndex === selectedGroupIndex
    property bool arrangeDropExpanded: false
    property bool isArrangeDropTarget: groupItem.launcher
                                       ? groupItem.launcher.arrangeDropTargetIndex === groupIndex : false
    property bool hasCrossGroupDropPreview: groupItem.launcher && groupItem.arrangingApps &&
                                           groupItem.launcher.arrangeDragSourceGroupIndex >= 0 &&
                                           groupItem.launcher.arrangeDragSourceGroupIndex !== groupIndex &&
                                           groupItem.launcher.arrangeDropTargetIndex === groupIndex &&
                                           groupItem.launcher.arrangeDropTargetAppIndex >= 0
    property string arrangeDropTargetItemId: groupItem.launcher
                                             ? groupItem.launcher.arrangeDropTargetItemId : ""
    property bool isArrangeSourceCollapsed: groupItem.launcher && groupItem.arrangingApps &&
                                           groupItem.launcher.arrangeDragSourceGroupIndex === groupIndex &&
                                           groupItem.launcher.arrangeDropExpandedIndex >= 0 &&
                                           groupItem.launcher.arrangeDropExpandedIndex !== groupIndex
    property bool showAppNames: true
    property bool arrangingApps: false

    property var accentColor
    property var notificationData:""
    property var iconMap: ({})
    property var labelMap: ({})
    property var apps: []
    property var pinnedShortcuts: []
    property var appOrder: []

    Component.onCompleted: {
        columnCount = Screen.desktopAvailableWidth < 446 ? 4 : Screen.desktopAvailableWidth > 800 ? 8 : 5
    }

    onWidthChanged: {
        if (width > 820) {
            columnCount = 8
        } else {
            columnCount = 5
        }
    }

    onTextInputChanged: {
        console.log("AppGroup " + groupIndex + " | onTextInputChanged")
        groupModel.update(groupItem.textInput)
    }

    onAppsChanged: {
        console.log("AppGroup " + groupIndex + " | onAppsChanged: " + groupItem.apps.length)
        groupModel.prepareModel()
    }

    onPinnedShortcutsChanged: {
        console.log("AppGroup " + groupIndex + " | onPinnedShortcutsChanged")
        console.debug("AppGroup " + groupIndex + " | Number of pinned shortcuts: " + groupItem.pinnedShortcuts.length)
        groupModel.prepareModel()
    }

    onDesaturationChanged: {
        console.log("AppGroup " + groupIndex + " | onDesaturationChanged to " + desaturation)
        groupGrid.forceLayout()
    }

    onBackgroundOpacityChanged: {
        groupGrid.forceLayout()
    }

    onSelectedGroupIndexChanged: {
        console.log("AppGroup " + groupIndex + " | Selected group changed to " + selectedGroupIndex)
        groupColumn.topPadding = groupItem.groupIndex === 0 ?
                    0 : groupItem.groupIndex === 1 && groupItem.selectedGroupIndex === 0 ?
                        groupItem.innerSpacing / 2 : groupItem.innerSpacing
    }

    function removePinnedShortcut(shortcutId) {
        if (groupItem.groupIndex === 0) {
            groupItem.pinnedShortcuts = groupItem.pinnedShortcuts.filter(function(item) {
                return item.shortcutId !== shortcutId
            })
        }
    }

    function getArrangementTargetAt(rootX, rootY) {
        var launcher = groupItem.launcher
        var headerPoint = groupHeader.mapFromItem(launcher, rootX, rootY)
        if (groupItem.arrangingApps && groupHeader.visible &&
                headerPoint.x >= 0 && headerPoint.x <= groupHeader.width &&
                headerPoint.y >= 0 && headerPoint.y <= groupHeader.height) {
            return { "groupIndex": groupItem.groupIndex, "groupKey": groupItem.groupKey,
                     "groupLabel": groupItem.groupLabel, "itemId": "", "isHeader": true,
                     "itemIndex": -1,
                     "needsExpand": !groupGrid.visible }
        }

        var emptyHintPoint = emptyGroupDropHint.mapFromItem(launcher, rootX, rootY)
        if (emptyGroupDropHint.visible && emptyHintPoint.x >= 0 &&
                emptyHintPoint.x <= emptyGroupDropHint.width && emptyHintPoint.y >= 0 &&
                emptyHintPoint.y <= emptyGroupDropHint.height) {
            return { "groupIndex": groupItem.groupIndex, "groupKey": groupItem.groupKey,
                     "groupLabel": groupItem.groupLabel, "itemId": "", "isHeader": false,
                     "itemIndex": groupModel.count,
                     "needsExpand": false }
        }

        if (!groupGrid.visible) return null
        var gridPoint = groupGrid.mapFromItem(launcher, rootX, rootY)
        if (gridPoint.x < 0 || gridPoint.x > groupGrid.width ||
                gridPoint.y < 0 || gridPoint.y > groupGrid.height) return null

        var targetIndex = groupGrid.indexAt(gridPoint.x, gridPoint.y)
        var itemId = targetIndex >= 0 ? groupModel.get(targetIndex).itemId : ""
        if (targetIndex < 0) targetIndex = groupModel.count
        return { "groupIndex": groupItem.groupIndex, "groupKey": groupItem.groupKey,
                 "groupLabel": groupItem.groupLabel, "itemId": itemId, "isHeader": false,
                 "itemIndex": targetIndex,
                 "needsExpand": false }
    }

    function getCurrentModelApps() {
        return groupModel.modelArr
    }

    function moveAppBefore(itemId, targetItemId) {
        var fromIndex = -1
        var targetIndex = -1
        for (var i = 0; i < groupModel.count; i++) {
            if (groupModel.get(i).itemId === itemId) fromIndex = i
            if (groupModel.get(i).itemId === targetItemId) targetIndex = i
        }
        if (fromIndex < 0 || targetIndex < 0 || fromIndex === targetIndex || fromIndex + 1 === targetIndex) return

        groupModel.move(fromIndex, fromIndex < targetIndex ? targetIndex - 1 : targetIndex, 1)

        var modelFromIndex = groupModel.modelArr.findIndex(function(app) {
            return app.itemId === itemId
        })
        var modelTargetIndex = groupModel.modelArr.findIndex(function(app) {
            return app.itemId === targetItemId
        })
        if (modelFromIndex >= 0 && modelTargetIndex >= 0) {
            var app = groupModel.modelArr.splice(modelFromIndex, 1)[0]
            if (modelFromIndex < modelTargetIndex) modelTargetIndex--
            groupModel.modelArr.splice(modelTargetIndex, 0, app)
        }
    }

    Column {
        id: groupColumn
        width: parent.width
        topPadding: groupItem.groupIndex === 0 ?
                        0 : groupItem.groupIndex === 1 && groupItem.selectedGroupIndex === 0 ?
                            groupItem.innerSpacing / 2 : groupItem.innerSpacing

        Button {
            id: groupHeader
            visible: groupItem.isHeaderVisible || groupItem.arrangingApps
            anchors.horizontalCenter: parent.horizontalCenter
            flat: true
            text: groupItem.groupLabel
            contentItem: Label {
                text: groupHeader.text === "AAAA" ? qsTr("Favorits") : groupHeader.text
                padding: groupItem.innerSpacing / 2
                color: Universal.foreground
                opacity: 0.5
                font.pointSize: groupItem.headerPointSize
            }
            background: Rectangle {
                color: groupItem.isArrangeDropTarget ? groupItem.accentColor : "transparent"
                border.color: groupItem.isArrangeDropTarget ? mainView.accentTextColor : Universal.foreground
                opacity: groupItem.isArrangeDropTarget ? 1.0 : 0.5
                radius: height / 2
            }
            scale: groupItem.isArrangeDropTarget ? 1.06 : 1.0
            Behavior on scale {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            onClicked: {
                groupItem.parent.showGroup(groupItem.groupIndex)
            }

            onPressAndHold: {
                if (!groupItem.arrangingApps && groupHeader.text !== "AAAA") {
                    groupItem.parent.openGroupContextMenu(groupHeader, groupGrid)
                }
            }

        }

        Label {
            id: groupHeader2
            visible: groupItem.isHeader2Visible && !groupItem.arrangingApps
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: groupItem.componentSpacing / 2
            bottomPadding: groupItem.componentSpacing / 2
            leftPadding: groupItem.innerSpacing / 2
            rightPadding: groupItem.innerSpacing / 2
            text: groupHeader.text
            color: Universal.foreground
            opacity: 0.5
            font.pointSize: groupItem.labelPointSize
            background: Rectangle {
                color: "transparent"
                border.color: "transparent"
            }
        }

        GridView {
            id: groupGrid
            width: parent.width
            height: groupItem.isArrangeSourceCollapsed ? 0 :
                    contentHeight + (groupItem.hasCrossGroupDropPreview ? cellHeight : 0)
            cellHeight: groupItem.showAppNames ? parent.width / groupItem.columnCount * 1.28 : parent.width / groupItem.columnCount
            cellWidth: parent.width / groupItem.columnCount
            visible: groupItem.isGridVisible || (groupItem.arrangingApps &&
                     (groupItem.arrangeDropExpanded ||
                      groupItem.launcher.arrangeDragSourceGroupIndex === groupItem.groupIndex))
            clip: !groupItem.isArrangeSourceCollapsed
            opacity: visible ? 1.0 : 0.0
            Behavior on opacity {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            interactive: false

            model: groupModel

            currentIndex: -1
            moveDisplaced: Transition {
                NumberAnimation {
                    properties: "x,y"
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            delegate: Rectangle {
                id: gridCell
                width: groupGrid.cellWidth
                height: groupGrid.cellHeight
                color: "transparent"
                opacity: groupItem.isArrangeSourceCollapsed && !arrangeDragArea.dragArmed ? 0 : 1
                transform: [
                    Translate { id: floatOffset },
                    Translate {
                        id: insertPreviewOffset
                        Behavior on x {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                        Behavior on y {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                    }
                ]
                scale: groupItem.arrangingApps && groupGrid.visible && !arrangeDragArea.dragArmed
                       ? 1.0 + groupItem.launcher.arrangeFloatProgress * 0.06 : 1.0
                Binding {
                    target: floatOffset
                    property: "y"
                    value: groupItem.arrangingApps && groupGrid.visible && !arrangeDragArea.dragArmed
                           ? (groupItem.launcher.arrangeFloatProgress - 0.5) * -5 : 0
                }
                Binding {
                    target: insertPreviewOffset
                    property: "x"
                    value: groupItem.hasCrossGroupDropPreview &&
                           index >= groupItem.launcher.arrangeDropTargetAppIndex
                           ? ((index + 1) % groupItem.columnCount -
                              index % groupItem.columnCount) * groupGrid.cellWidth : 0
                }
                Binding {
                    target: insertPreviewOffset
                    property: "y"
                    value: groupItem.hasCrossGroupDropPreview &&
                           index >= groupItem.launcher.arrangeDropTargetAppIndex
                           ? (Math.floor((index + 1) / groupItem.columnCount) -
                              Math.floor(index / groupItem.columnCount)) * groupGrid.cellHeight : 0
                }

                property var gradientColor: Universal.background
                property var overlayColor: Universal.foreground

                Rectangle {
                    id: gridCircle
                    anchors.top: gridButton.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: parent.width * 0.55
                    width: parent.width * 0.55
                    color: Universal.foreground
                    opacity: Universal.theme === Universal.Light ? 0.1 : 0.2
                    radius: width * 0.5
                }

                Button {
                    id: gridButton
                    anchors.top: parent.top
                    anchors.centerIn: gridCell
                    topPadding: (gridCircle.height - buttonIcon.height) / 2 //groupItem.innerSpacing / 2
                    width: parent.width
                    text: model.label
                    contentItem: Column {
                        spacing: groupItem.showAppNames ? gridCell.width * 0.25 : 0
                        Item {
                            id: iconContainer
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: gridButton.width * 0.35
                            height: width
                            Image {
                                id: buttonIcon
                                anchors.fill: parent
                                source: model.package in groupItem.iconMap && (model.shortcutId === undefined || model.shortcutId.length === 0) && desaturation === 1.0
                                        ? Qt.resolvedUrl(groupItem.iconMap[model.package]) : "data:image/png;base64," + model.icon
                                cache: false
                            }
                            ColorOverlay {
                                anchors.fill: buttonIcon
                                source: buttonIcon
                                color: gridCell.overlayColor
                                visible: (model.package in groupItem.iconMap) && model.shortcutId === undefined && desaturation === 1.0
                            }
                            Desaturate {
                                anchors.fill: buttonIcon
                                source: buttonIcon
                                desaturation: groupItem.desaturation
                                visible: groupItem.desaturation > 0
                            }
                        }
                        Label {
                            id: buttonLabel
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: gridButton.width - groupItem.innerSpacing
                            horizontalAlignment: contentWidth > gridButton.width - groupItem.innerSpacing ? Text.AlignLeft
                                                                                                          : Text.AlignHCenter
                            text: gridButton.text
                            font.pointSize: groupItem.labelPointSize
                            clip: groupItem.backgroundOpacity === 1.0 ? true : false
                            elide: groupItem.backgroundOpacity === 1.0 ? Text.ElideNone :  Text.ElideRight
                            visible: groupItem.showAppNames
                        }
                    }
                    flat:true
                    scale: groupItem.arrangingApps && groupItem.arrangeDropTargetItemId === model.itemId ? 1.08 : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }
                    background: Rectangle {
                        color: "transparent"
                        border.color: "transparent"
                    }
                    onClicked: {
                        if (groupGrid.currentIndex > -1) {
                            groupItem.parent.closeAppContextMenu()
                            groupGrid.currentIndex = -1
                        } else if (model.package.length > 0) {
                            console.log("AppGroup | App " + model.label + " selected")
                            // As a workaround for a missing feature in the phone app
                            if (model.package === groupItem.phoneApp) {
                                if (groupItem.newCalls) {
                                    AN.SystemDispatcher.dispatch("volla.launcher.dialerAction", {"app": groupItem.phoneApp, "action": "log"})
                                    AN.SystemDispatcher.dispatch("volla.launcher.updateCallsAsRead", { })
                                } else {
                                    AN.SystemDispatcher.dispatch("volla.launcher.dialerAction", {"app": groupItem.phoneApp})
                                }
                            } else if (model.shortcutId !== undefined && model.shortcutId.length > 0) {
                                AN.SystemDispatcher.dispatch("volla.launcher.launchShortcut", {"shortcutId": model.shortcutId, "package": model.package})
                            } else {
                                AN.SystemDispatcher.dispatch("volla.launcher.runAppAction",
                                                             {"appId": model.package, "class": model.className,
                                                              "userHandle": Math.floor(model.userHandle), "isCloned": model.isCloned})
                            }
                            AN.SystemDispatcher.dispatch("volla.launcher.clearRedDot", {"package": model.package})
                        }
                    }
                    onPressAndHold: {
                        if (groupItem.arrangingApps) return
                        groupGrid.currentIndex = index
                        if (model.shortcutId !== undefined && model.shortcutId.length > 0) {
                            var modelElem = groupModel.modelArr.filter(modelElem => modelElem.shortcutId === model.shortcutId)
                        } else {
                            modelElem = groupModel.modelArr.filter(modelElem => modelElem.package === model.package)
                        }
                        groupItem.parent.openAppContextMenu(modelElem[0], gridCell, groupGrid)
                    }
                }

                LinearGradient {
                    id: labelTruncator
                    x: gridButton.contentItem.x + buttonLabel.x + buttonLabel.width - width
                    y: gridButton.contentItem.y + buttonLabel.y
                    height: buttonLabel.height
                    width: Math.min(groupItem.innerSpacing, buttonLabel.width)
                    start: Qt.point(0, 0)
                    end: Qt.point(width, 0)
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: "#00000000"
                        }
                        GradientStop {
                            position: 1.0
                            color: gridCell.gradientColor
                        }
                    }
                    visible: groupItem.backgroundOpacity === 1.0 &&
                             buttonLabel.contentWidth > buttonLabel.width
                }

                Rectangle {
                    id: notificationBadge
                    visible: groupItem.messageApp.includes(model.package) ? groupItem.unreadMessages
                                                                          : model.package === groupItem.phoneApp ? groupItem.newCalls
                                                                          : groupItem.notificationData.hasOwnProperty(model.package) ? true : false
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.topMargin: 6.0
                    anchors.leftMargin: (parent.width - parent.width * 0.6) * 0.5
                    width: parent.width * 0.15
                    height: parent.width * 0.15
                    radius: height * 0.5
                    color:  accentColor
                }

                Rectangle {
                    id: cloneBadge
                    visible: model.isCloned > 0 && model.package in groupItem.iconMap
                    anchors.bottom: gridCircle.bottom
                    anchors.right: gridCircle.right
                    width: parent.width * 0.15
                    height: parent.width * 0.15
                    radius: height * 0.5
                    color:  accentColor

                    Component.objectName: {
                        color.r = 1 - color.r
                        color.g = 1 - color.g
                        color.b = 1 - color.b
                    }
                }

                MouseArea {
                    id: arrangeDragArea
                    anchors.fill: parent
                    enabled: groupItem.arrangingApps
                    z: 3
                    preventStealing: dragArmed
                    pressAndHoldInterval: 350

                    property real pressOffsetX: 0
                    property real pressOffsetY: 0
                    property bool dragArmed: false
                    property bool hasDragged: false
                    property string appItemId: ""
                    property int appGroupIndex: -1

                    onPressed: {
                        pressOffsetX = mouse.x
                        pressOffsetY = mouse.y
                        appItemId = gridCell.appItemId
                        appGroupIndex = gridCell.appGroupIndex
                        groupItem.launcher.arrangeDragSourceGroupIndex = appGroupIndex
                        dragArmed = false
                        hasDragged = false
                    }
                    onPressAndHold: {
                        dragArmed = true
                        gridCell.z = 4
                        var launcher = groupItem.launcher
                        var point = arrangeDragArea.mapToItem(launcher, mouse.x, mouse.y)
                        launcher.startArrangeDrag(gridCell, appGroupIndex, appItemId,
                                                  point.x, point.y, pressOffsetX, pressOffsetY)
                    }
                    onPositionChanged: {
                        if (dragArmed) {
                            hasDragged = true
                            var launcher = groupItem.launcher
                            var rootPoint = arrangeDragArea.mapToItem(launcher, mouse.x, mouse.y)
                            launcher.updateArrangeDrag(rootPoint.x, rootPoint.y)
                            launcher.updateArrangeDropTargetAt(rootPoint.x, rootPoint.y, arrangeDragArea)
                        }
                    }
                    onReleased: {
                        var launcher = groupItem.launcher
                        var itemId = arrangeDragArea.appItemId
                        var sourceGroupIndex = arrangeDragArea.appGroupIndex
                        var point = arrangeDragArea.mapToItem(launcher, mouse.x, mouse.y)
                        var shouldCommit = dragArmed && hasDragged
                        gridCell.z = 0
                        dragArmed = false
                        if (shouldCommit) {
                            launcher.updateArrangeDropTargetAt(point.x, point.y, arrangeDragArea)
                            launcher.completeArrangeDrop(itemId, sourceGroupIndex)
                        } else {
                            launcher.endArrangeDrag()
                        }
                    }
                    onCanceled: {
                        var launcher = groupItem.launcher
                        var sourceGroupKey = groupItem.groupKey
                        var shouldRestoreOrder = hasDragged
                        gridCell.z = 0
                        dragArmed = false
                        hasDragged = false
                        launcher.endArrangeDrag()
                        if (shouldRestoreOrder) launcher.refreshAppGroups(sourceGroupKey)
                    }
                }

                property string appItemId: model.itemId
                property int appGroupIndex: groupItem.groupIndex
            }

            Behavior on contentHeight {
                NumberAnimation {
                    duration: 250.0
                }
            }
        }

        Label {
            id: emptyGroupDropHint
            visible: groupItem.isEmptyCustomGroup && groupModel.count === 0 &&
                     (groupItem.isGridVisible || (groupItem.arrangingApps && groupItem.arrangeDropExpanded))
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("Drag apps here")
            color: Universal.foreground
            opacity: 0.65
            font.pointSize: groupItem.labelPointSize
            topPadding: groupItem.componentSpacing
            bottomPadding: groupItem.componentSpacing
        }

        WorkerScript {
            id: groupModelWorker
            source: "scripts/apps.mjs"

            property bool isReady: false

            onMessage: {
                console.debug("AppGroup " + groupIndex + " | Worker message received")
                groupModel.modelArr = messageObject.apps
                groupHeader.text = groupLabel.toLowerCase() === "apps"  ? "+" + groupModel.count + " " + groupLabel : groupLabel
                groupItem.visible = groupModel.count > 0 || groupItem.isEmptyCustomGroup
            }

            Component.onCompleted: {
                console.debug("AppGroup " + groupIndex + " | Workerscript established" );
                isReady = true
                if (groupModel.pendingMessage !== undefined) {
                    console.debug("AppGroup " + groupIndex + " | Will send message to Workerscript" );
                    sendMessage(groupModel.pendingMessage)
                }
            }
        }

        ListModel {
            id: groupModel

            property var modelArr: new Array
            property var pendingMessage

//            onCountChanged: {
//                console.log("AppGroup " + groupIndex + " | Number of grid itens changed: " + count)
//            }

            // Call this method, if apps or shortcuts have been changed
            function prepareModel() {
                console.debug("AppGroup " + groupIndex + " | Will prepare model")
                if (groupModelWorker.isReady) {
                    console.debug("AppGroup " + groupIndex + " | Will send worker message")
                    groupModelWorker.sendMessage({
                        "apps": groupItem.pinnedShortcuts.concat(groupItem.apps),
                        "labelMap" : groupItem.labelMap,
                        "appOrder": groupItem.appOrder,
                        "model" : groupModel,
                        "text" : groupItem.textInput
                    })
                } else {
                    console.debug("AppGroup " + groupIndex + " | Will define pending message for script")
                    pendingMessage = {
                        "apps": groupItem.pinnedShortcuts.concat(groupItem.apps),
                        "labelMap" : groupItem.labelMap,
                        "appOrder": groupItem.appOrder,
                        "model" : groupModel,
                        "text" : groupItem.textInput
                    }
                }
            }

            // Call this method to update the grid content
            function update(text) {
                console.log("AppGroup " + groupIndex + " | Update model with text input: " + text)

                var filteredGridDict = new Object
                var filteredGridItem
                var gridItem
                var found
                var i

                console.log("AppGroup " + groupIndex + " | Model '" + groupItem.groupLabel + "' has " + modelArr.length + " elements")
                console.log("AppGroup " + groupIndex + " | Model '" + groupItem.groupLabel + "' has " + count + " elements")

                // filter model
                for (i = 0; i < modelArr.length; i++) {
                    filteredGridItem = modelArr[i]
                    var modelItemName = modelArr[i].label
                    var modelItemId = modelArr[i].itemId
                    if (text.length === 0 || modelItemName.toLowerCase().includes(text.toLowerCase())) {
                        filteredGridDict[modelItemId] = filteredGridItem
                    }
                }

                var existingGridDict = new Object
                for (i = 0; i < count; ++i) {
                    modelItemId = get(i).itemId
                    existingGridDict[modelItemId] = true
                }

                // remove items no longer in filtered set
                i = 0
                while (i < count) {
                    modelItemId = get(i).itemId
                    found = filteredGridDict.hasOwnProperty(modelItemId)
                    if (!found) {
                        console.log("AppGrop | Remove " + modelItemId)
                        remove(i)
                    } else {
                        i++
                    }
                }

                // add new items
                var keys = Object.keys(filteredGridDict)
                keys.forEach(function(key) {
                    found = existingGridDict.hasOwnProperty(key)
                    if (!found) {
                        // for simplicity, just adding to end instead of corresponding position in original list
                        filteredGridItem = filteredGridDict[key]
                        console.debug("AppGroup " + groupIndex + " | * Will append " + key)
                        append(filteredGridItem)
                    }
                })

                groupHeader.text = groupLabel.toLowerCase() === "apps"  ? "+" + count + " " + groupLabel : groupLabel
                groupItem.visible = count > 0 || groupItem.isEmptyCustomGroup
                sortModel()
            }

            function sortModel() {
                var n;
                var i;
                var orderIndex = {}
                for (i = 0; i < groupItem.appOrder.length; i++) {
                    orderIndex[groupItem.appOrder[i]] = i
                }
                for (n = 0; n < count; n++) {
                    for (i=n+1; i < count; i++) {
                        var firstOrder = orderIndex[get(n).itemId]
                        var secondOrder = orderIndex[get(i).itemId]
                        var shouldMove = firstOrder !== undefined || secondOrder !== undefined
                                ? (firstOrder === undefined || (secondOrder !== undefined && firstOrder > secondOrder))
                                : get(n).label.toLowerCase() > get(i).label.toLowerCase()
                        if (shouldMove) {
                            move(i, n, 1);
                            n = 0;
                        }
                    }
                }
            }
        }

        Connections {
            target: AN.SystemDispatcher
            onDispatched: {
                if (type === "volla.launcher.callCountResponse") {
                    console.log("AppGroup " + groupIndex + " | Missed calls: " + message["callsCount"])
                    groupItem.newCalls = message["callsCount"] > 0
                } else if (type === "volla.launcher.threadsCountResponse") {
                    console.log("AppGroup " + groupIndex + " | Unread messages: " + message["threadsCount"])
                    groupItem.unreadMessages = message["threadsCount"] > 0
                } else if(type === "volla.launcher.otherAppNotificationResponce") {
                    groupItem.notificationData = message["Notification"]
                }
            }
        }
    }
}
