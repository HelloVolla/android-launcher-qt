import QtQuick 2.12
import QtQuick.Window 2.2
import QtQuick.Controls 2.5
import QtQuick.Controls.Universal 2.12
import QtQuick.XmlListModel 2.12
import QtGraphicalEffects 1.12
import Qt.labs.settings 1.0
import AndroidNative 1.0 as AN
import FileIO 1.0

LauncherPage {
    id: appLauncher
    anchors.fill: parent    

    property string textInput
    property var textInputField
    property string favoritsLabel: "AAAA"
    property real labelPointSize: 16

    property var appGroups: [] // QML elements with app grids
    property var pinnedShortcuts: []

    property int appCount: 0
    property int selectedGroup: 0
    property int maxAppCount: mainView.isTablet ? 15 : 12
    property bool arrangingApps: false
    property int arrangeDropTargetIndex: -1
    property int arrangeDropTargetAppIndex: -1
    property int arrangeDropExpandedIndex: -1
    property string arrangeDropTargetItemId: ""
    property int arrangePendingGroupIndex: -1
    property int arrangeDragSourceGroupIndex: -1
    property bool arrangeDragActive: false
    property var arrangeDragSourceItem: null
    property real arrangeDragX: 0
    property real arrangeDragY: 0
    property real arrangeDragOffsetX: 0
    property real arrangeDragOffsetY: 0
    property real arrangeFloatProgress: 0

    property double lastAppsCheck: 0.0

    onTextInputChanged: {
        console.log("AppGrid | Text input changed: " + appLauncher.textInput)
        for (var i = 0; i < appLauncher.appGroups.length; i++) {
            var appGroup = appLauncher.appGroups[i]
            appGroup.textInput = appLauncher.textInput
        }
    }

    function updateAppLauncher(key, value) {
        console.log("AppGrid | Will update app launcher: " + key + ", " + value)
        if (key === "backgroundOpacity") {
            for (var i = 0; i < appLauncher.appGroups.length; i++) {
                var appGroup = appLauncher.appGroups[i]
                if (value !== undefined) {
                    appGroup.backgroundOpacity = value
                }
            }
        } else if (key === "useCategories") {
            settings.useCategories = value
            appLauncher.selectedGroup = 0
            var apps = getAllApps()
            appLauncher.destroyAppGroups()
            appLauncher.createAppGroups(getGroupedAppsAndShortcuts(apps))
        } else if (key === "useGroupedApps") {
            settings.useGroupedApps = value
            appLauncher.selectedGroup = 0
            apps = getAllApps()
            appLauncher.destroyAppGroups()
            appLauncher.createAppGroups(getGroupedAppsAndShortcuts(apps))
        } else if (key === "coloredIcons") {
            settings.useColoredIcons = value
            for (i = 0; i < appLauncher.appGroups.length; i++) {
                appGroup = appLauncher.appGroups[i]
                appGroup.desaturation = value ? 0.0 : 1.0
            }
        } else if (key === "showAppNames") {
            settings.showAppNames = value
            for (i = 0; i < appLauncher.appGroups.length; i++) {
                appGroup = appLauncher.appGroups[i]
                appGroup.showAppNames = value
            }
        }
    }

    function updateNotifications() {
        AN.SystemDispatcher.dispatch("volla.launcher.callCountAction", {"is_read": 0})
        AN.SystemDispatcher.dispatch("volla.launcher.threadsCountAction", {"read": 0})
        AN.SystemDispatcher.dispatch("volla.launcher.otherAppNotificationAction", {"read": 0})
    }

    function getAllApps() {
        var allApps = new Array
         for (var i = 0; i < appLauncher.appGroups.length; i++) {
             var appGroup = appLauncher.appGroups[i]
             allApps = allApps.concat(appGroup.apps)
        }
        return allApps
    }

    function getGroupedAppsAndShortcuts(apps) {
        console.debug("AppGrid | getGroupedAppsAndShortcuts: " + apps.length + " apps")
        var groupedApps = new Array

        // A. Group most frequent apps
        // B. Group apps by categries
        // C. Show custom app groups, of not A or B

        if (settings.useGroupedApps) {
            apps.sort(function(a, b) { return b["statistic"] - a["statistic"] })

            if (apps.length > appLauncher.maxAppCount) {
                var appsAndShortcuts = apps.slice(0, appLauncher.maxAppCount).concat(appLauncher.pinnedShortcuts)
                groupedApps.push( { "groupKey": "most-used", "groupLabel": qsTr("Most used"), "apps": appsAndShortcuts} )

                if (settings.useCategories) {
                    var remainingApps = apps.slice(appLauncher.maxAppCount)
                    createAppGroupsByCategory(remainingApps, groupedApps, false) // todo: test updated dictionary
                } else {
                    groupedApps.push( { "groupKey": "apps", "groupLabel": qsTr("apps"), "apps": apps.slice(appLauncher.maxAppCount) } )
                }
            } else {
                groupedApps.push( { "groupKey": "most-used", "groupLabel": qsTr("Most used"), "apps": apps.slice(0) } )
            }
        } else if (settings.useCategories) {
            appsAndShortcuts = apps.concat(appLauncher.pinnedShortcuts)
            createAppGroupsByCategory(appsAndShortcuts, groupedApps, false)
        } else {
            var customGroups = settings.getCustomGroups()
            console.debug("AppGrid | getGroupedAppsAndShortcuts: customGroups " + Object.keys(customGroups).length)
            console.debug("AppGrid | getGroupedAppsAndShortcuts: customGroups " + JSON.stringify(customGroups))
            appsAndShortcuts = apps.concat(appLauncher.pinnedShortcuts)
            appsAndShortcuts.forEach(function (app, index) {
                var itemId = app.shortcutId !== undefined ? app.shortcutId : app.package
                var filteredGroupNames = Object.keys(customGroups).filter(key => customGroups[key].includes(itemId))
                if (filteredGroupNames.length > 0) {
                    app.customCategory = filteredGroupNames[0]
                }
            })
            createAppGroupsByCategory(appsAndShortcuts, groupedApps, true)
        }

        var customGroups = settings.getCustomGroups()
        Object.keys(customGroups).forEach(function(customGroupName) {
            var customGroupKey = "custom:" + customGroupName
            var exists = groupedApps.some(function(group) {
                return group.groupKey === customGroupKey
            })
            if (!exists) {
                groupedApps.push({ "groupKey": customGroupKey, "groupLabel": customGroupName,
                                   "apps": [], "isEmptyCustomGroup": true })
            }
        })

        applyArrangementAssignments(groupedApps)
        return groupedApps
    }

    function appIdentifier(app) {
        if (app.shortcutId !== undefined && app.shortcutId.length > 0) return app.shortcutId
        if (app.appId !== undefined && app.appId.length > 0) return app.appId
        return app.package
    }

    function applyArrangementAssignments(groupedApps) {
        var assignments = settings.getArrangedGroups()
        Object.keys(assignments).forEach(function(itemId) {
            var assignment = assignments[itemId]
            var sourceGroup
            var sourceIndex = -1
            for (var i = 0; i < groupedApps.length && sourceIndex < 0; i++) {
                sourceIndex = groupedApps[i].apps.findIndex(function(app) {
                    return appIdentifier(app) === itemId
                })
                if (sourceIndex >= 0) sourceGroup = groupedApps[i]
            }
            if (sourceIndex < 0 || !assignment || !assignment.key || sourceGroup.groupKey === assignment.key) return

            var app = sourceGroup.apps.splice(sourceIndex, 1)[0]
            var targetGroup = groupedApps.find(function(group) {
                return group.groupKey === assignment.key
            })
            if (targetGroup === undefined) {
                targetGroup = {
                    "groupKey": assignment.key,
                    "groupLabel": assignment.label || assignment.key,
                    "apps": []
                }
                groupedApps.push(targetGroup)
            }
            targetGroup.apps.push(app)
            targetGroup.isEmptyCustomGroup = false
        })
        for (var groupIndex = groupedApps.length - 1; groupIndex >= 0; groupIndex--) {
            if (groupedApps[groupIndex].apps.length === 0 && !groupedApps[groupIndex].isEmptyCustomGroup) {
                groupedApps.splice(groupIndex, 1)
            }
        }
    }

    function createAppGroupsByCategory(appsToGroup, groupedApps, useCustomGroups) {
        console.debug("AppGrid | createAppGroupsByCategory: ", appsToGroup.length, groupedApps.length, useCustomGroups)
        if (appsToGroup.length === 0) return

        var categoryKey = useCustomGroups ? "customCategory" : "category"

        appsToGroup.sort(function(a, b) {
            var aa = a[categoryKey] !== undefined ? a[categoryKey] : "ZZZZ"
            var bb = b[categoryKey] !== undefined ? b[categoryKey] : "ZZZZ"
            if (aa > bb) return 1
            else if (aa < bb) return -1
            else return 0
        })
        var groupLabel
        var groupKey
        var someApps
        for (var i = 0; i < appsToGroup.length; i++) {
            var app = appsToGroup[i]
            var rawCategory = app[categoryKey]
            var category = rawCategory === undefined || rawCategory === "" ? qsTr("Other apps") : rawCategory
            if (category !== groupLabel) {
                if (groupLabel !== undefined) {
                    console.debug("AppGrid | createAppGroupsByCategory: Will push " + groupLabel + ": " + someApps.length)
                    groupedApps.push({"groupKey": groupKey,
                                      "groupLabel": groupLabel, "apps": someApps})
                }
                groupLabel = category
                groupKey = (useCustomGroups ? "custom:" : "category:")
                        + (rawCategory === undefined || rawCategory === "" ? "other-apps" : rawCategory)
                someApps = new Array
            }
            someApps.push(app)
        }
        console.debug("AppGrid | createAppGroupsByCategory: Will finally push " + groupLabel + ": " + someApps.length)
        groupedApps.push({"groupKey": groupKey,
                          "groupLabel": groupLabel, "apps": someApps})

    }

    function createAppGroups(groupedApps) {
        console.log("AppGrid | Will create app grids for " + groupedApps.length + " group(s).")
        groupedApps.forEach(function(appGroupInfos, index) {
            console.log("AppGrid | Will create group " + index)
            var apps = appGroupInfos.apps.filter(e => e.shortcutId === undefined)
            var pinnedShortcuts = appGroupInfos.apps.filter(e => e.shortcutId !== undefined)
            var component = Qt.createComponent("/AppGroup.qml", appLauncherColumn)
            var properties = { "groupLabel": appGroupInfos["groupLabel"],
                               "groupKey": appGroupInfos["groupKey"],
                               "groupIndex": index,
                               "selectedGroupIndex": appLauncher.selectedGroup,
                               "textInput": appLauncher.textInput,
                               "iconMap": mainView.iconMap,
                               "labelMap": mainView.labelMap,
                               "phoneApp": mainView.phoneApp,
                               "messageApp": mainView.messageApp,
                               "labelPointSize": appLauncher.labelPointSize,
                               "headerPointSize": mainView.mediumFontSize,
                               "fontFamilyName" : regularFont.name,
                               "innerSpacing": mainView.innerSpacing,
                               "componentSpacing" : mainView.componentSpacing,
                               "backgroundOpacity": mainView.backgroundOpacity,
                               "accentColor": mainView.accentColor,
                               "desaturation": settings.useColoredIcons ? 0.0 : 1.0,
                               "showAppNames": settings.showAppNames,
                               "arrangingApps": appLauncher.arrangingApps,
                               "launcher": appLauncher,
                               "isEmptyCustomGroup": appGroupInfos.isEmptyCustomGroup === true &&
                                       appGroupInfos.apps.length === 0,
                               "appOrder": settings.getAppOrder(),
                               "pinnedShortcuts": pinnedShortcuts !== undefined ? pinnedShortcuts : new Array,
                               "apps": apps !== undefined ? apps : new Array}
            if (component.status !== Component.Ready) {
                if (component.status === Component.Error)
                    console.debug("AppGrid | Error: "+ component.errorString() );
            }
            var object = component.createObject(appLauncherColumn, properties)
            appLauncher.appGroups.push(object)
        })
    }

    function destroyAppGroups() {
        for (var i = 0; i < appLauncher.appGroups.length; i++) {
            var appGroup = appLauncher.appGroups[i]
            appGroup.destroy()
        }
        appLauncher.appGroups = new Array
    }

    function refreshAppGroups(preferredGroupKey) {
        var apps = appLauncher.getAllApps()
        var groupedApps = appLauncher.getGroupedAppsAndShortcuts(apps)
        appLauncher.destroyAppGroups()
        appLauncher.createAppGroups(groupedApps)
        var selectedIndex = groupedApps.findIndex(function(group) {
            return group.groupKey === preferredGroupKey
        })
        appLauncherColumn.showGroup(selectedIndex >= 0 ? selectedIndex : 0)
    }

    function moveAppToGroup(itemId, groupKey, groupLabel, targetItemId) {
        if (!itemId || !groupKey || itemId === targetItemId) return

        var order = settings.getAppOrder()
        if (order.length === 0) {
            appLauncher.appGroups.forEach(function(group) {
                var groupApps = group.pinnedShortcuts.concat(group.apps).slice()
                groupApps.sort(function(a, b) {
                    return a.label.toLowerCase().localeCompare(b.label.toLowerCase())
                })
                groupApps.forEach(function(app) {
                    var appId = appLauncher.appIdentifier(app)
                    if (appId && order.indexOf(appId) < 0) order.push(appId)
                })
            })
        }

        var oldIndex = order.indexOf(itemId)
        if (oldIndex >= 0) order.splice(oldIndex, 1)
        var targetIndex = targetItemId ? order.indexOf(targetItemId) : -1
        if (targetIndex >= 0) order.splice(targetIndex, 0, itemId)
        else order.push(itemId)

        var assignments = settings.getArrangedGroups()
        assignments[itemId] = { "key": groupKey, "label": groupLabel }
        var customGroups = settings.getCustomGroups()
        var appToMove = appLauncher.getAllApps().concat(appLauncher.pinnedShortcuts).find(function(app) {
            return appLauncher.appIdentifier(app) === itemId
        })
        var customGroupItemId = appToMove && appToMove.shortcutId !== undefined
                ? appToMove.shortcutId : appToMove ? appToMove.package : itemId
        Object.keys(customGroups).forEach(function(name) {
            customGroups[name] = customGroups[name].filter(function(id) {
                return id !== customGroupItemId
            })
        })
        if (groupKey.indexOf("custom:") === 0) {
            if (customGroups[groupLabel] !== undefined && customGroups[groupLabel].indexOf(customGroupItemId) < 0) {
                customGroups[groupLabel].push(customGroupItemId)
            }
        }
        settings.setCustomGroups(customGroups)
        settings.setAppOrder(order)
        settings.setArrangedGroups(assignments)
        settings.sync()
        refreshAppGroups(groupKey)
    }

    function createEmptyCustomGroup(groupLabel) {
        var customGroups = settings.getCustomGroups()
        if (customGroups.hasOwnProperty(groupLabel)) {
            mainView.showToast(qsTr("A group with this name already exists."))
            return false
        }

        customGroups[groupLabel] = []
        settings.setCustomGroups(customGroups)
        settings.sync()
        var currentGroupKey = appGroups[selectedGroup] ? appGroups[selectedGroup].groupKey : ""
        refreshAppGroups(currentGroupKey)
        return true
    }

    function persistCurrentAppOrder() {
        var order = []
        for (var i = 0; i < appGroups.length; i++) {
            var groupApps = appGroups[i].getCurrentModelApps()
            for (var j = 0; j < groupApps.length; j++) {
                var itemId = appIdentifier(groupApps[j])
                if (itemId && order.indexOf(itemId) < 0) order.push(itemId)
            }
        }
        settings.setAppOrder(order)
        settings.sync()
    }

    function arrangeAlphabetically() {
        settings.setAppOrder([])
        settings.sync()
        refreshAppGroups(appGroups[selectedGroup] ? appGroups[selectedGroup].groupKey : "")
    }

    function expandArrangeDropTarget(groupIndex) {
        appLauncher.arrangeDropTargetIndex = groupIndex
        appLauncher.arrangeDropTargetAppIndex = -1
        appLauncher.arrangeDropExpandedIndex = groupIndex
        appLauncher.arrangeDropTargetItemId = ""
        for (var i = 0; i < appGroups.length; i++) {
            appGroups[i].arrangeDropExpanded = i === groupIndex
        }
    }

    function startArrangeDrag(sourceItem, sourceGroupIndex, itemId, x, y, offsetX, offsetY) {
        appLauncher.arrangeDragSourceItem = sourceItem
        appLauncher.arrangeDragSourceGroupIndex = sourceGroupIndex
        appLauncher.arrangeDragActive = true
        appLauncher.arrangeDragX = x
        appLauncher.arrangeDragY = y
        appLauncher.arrangeDragOffsetX = offsetX
        appLauncher.arrangeDragOffsetY = offsetY
    }

    function updateArrangeDrag(x, y) {
        appLauncher.arrangeDragX = x
        appLauncher.arrangeDragY = y
    }

    function endArrangeDrag() {
        arrangeGroupHoverTimer.stop()
        appLauncher.arrangePendingGroupIndex = -1
        appLauncher.arrangeDropTargetIndex = -1
        appLauncher.arrangeDropTargetAppIndex = -1
        appLauncher.arrangeDropExpandedIndex = -1
        appLauncher.arrangeDropTargetItemId = ""
        appLauncher.arrangeDragSourceGroupIndex = -1
        appLauncher.arrangeDragActive = false
        appLauncher.arrangeDragSourceItem = null
        appLauncher.arrangeDragOffsetX = 0
        appLauncher.arrangeDragOffsetY = 0
        for (var i = 0; i < appGroups.length; i++) {
            appGroups[i].arrangeDropExpanded = false
        }
    }

    function updateArrangeDropTargetAt(x, y, dragSource) {
        var target = null
        for (var i = 0; i < arrangeGroupRepeater.count; i++) {
            var chip = arrangeGroupRepeater.itemAt(i)
            if (!chip || !chip.visible) continue
            var chipPoint = chip.mapFromItem(appLauncher, x, y)
            if (chipPoint.x >= 0 && chipPoint.x <= chip.width &&
                    chipPoint.y >= 0 && chipPoint.y <= chip.height) {
                var targetGroup = appGroups[i]
                target = { "groupIndex": i, "groupKey": targetGroup.groupKey,
                           "groupLabel": targetGroup.groupLabel, "itemId": "", "isHeader": true,
                           "itemIndex": -1,
                           "needsExpand": !targetGroup.isGridVisible && !targetGroup.arrangeDropExpanded }
                break
            }
        }

        if (target === null) {
            for (i = 0; i < appGroups.length; i++) {
                target = appGroups[i].getArrangementTargetAt(x, y)
                if (target !== null) break
            }
        }
        if (target === null) {
            var isInsideLauncher = x >= 0 && x <= appLauncher.width &&
                    y >= 0 && y <= appLauncher.height
            if (isInsideLauncher && appLauncher.arrangePendingGroupIndex >= 0) {
                appLauncher.arrangeDropTargetIndex = appLauncher.arrangePendingGroupIndex
                appLauncher.arrangeDropTargetAppIndex = -1
                appLauncher.arrangeDropTargetItemId = ""
                return
            }
            if (isInsideLauncher && appLauncher.arrangeDropExpandedIndex >= 0) {
                appLauncher.arrangeDropTargetIndex = appLauncher.arrangeDropExpandedIndex
                appLauncher.arrangeDropTargetAppIndex = -1
                appLauncher.arrangeDropTargetItemId = ""
                return
            }
            arrangeGroupHoverTimer.stop()
            appLauncher.arrangePendingGroupIndex = -1
            appLauncher.arrangeDropTargetIndex = -1
            appLauncher.arrangeDropTargetAppIndex = -1
            appLauncher.arrangeDropExpandedIndex = -1
            appLauncher.arrangeDropTargetItemId = ""
            for (i = 0; i < appGroups.length; i++) {
                appGroups[i].arrangeDropExpanded = false
            }
            return
        }

        appLauncher.arrangeDropTargetIndex = target.groupIndex
        appLauncher.arrangeDropTargetAppIndex = target.itemIndex
        if (target.isHeader && target.needsExpand) {
            if (appLauncher.arrangePendingGroupIndex !== target.groupIndex) {
                appLauncher.arrangePendingGroupIndex = target.groupIndex
                arrangeGroupHoverTimer.restart()
            }
        } else {
            arrangeGroupHoverTimer.stop()
            appLauncher.arrangePendingGroupIndex = -1
        }
        appLauncher.arrangeDropTargetItemId = target.itemId

        if (dragSource && dragSource.appGroupIndex === target.groupIndex && target.itemId &&
                dragSource.appItemId !== target.itemId) {
            appGroups[target.groupIndex].moveAppBefore(dragSource.appItemId, target.itemId)
        }
    }

    function completeArrangeDrop(itemId, sourceGroupIndex) {
        var targetIndex = appLauncher.arrangeDropTargetIndex
        var targetItemId = appLauncher.arrangeDropTargetItemId
        if (targetIndex < 0 || targetIndex >= appGroups.length) {
            endArrangeDrag()
            if (sourceGroupIndex >= 0 && sourceGroupIndex < appGroups.length) {
                var sourceGroupKey = appGroups[sourceGroupIndex].groupKey
                refreshAppGroups(sourceGroupKey)
            }
            return
        }

        var targetGroup = appGroups[targetIndex]
        if (targetItemId && targetItemId === itemId) {
            var currentGroupKey = sourceGroupIndex >= 0 && sourceGroupIndex < appGroups.length
                    ? appGroups[sourceGroupIndex].groupKey : targetGroup.groupKey
            persistCurrentAppOrder()
            endArrangeDrag()
            refreshAppGroups(currentGroupKey)
            return
        }

        endArrangeDrag()
        moveAppToGroup(itemId, targetGroup.groupKey, targetGroup.groupLabel, targetItemId)
    }

    function updateCustomGroupOfApp(appToUpdate, appGroupName) {
        console.debug("AppGrid | updateCustomGroupOfApp: " + appToUpdate + ", " + appGroupName)
        var customGroups = settings.getCustomGroups()
        var apps = appLauncher.getAllApps().concat(appLauncher.pinnedShortcuts)
//        for (var i = 0; i < apps.length; i++) {
//            Object.keys(apps[i]).forEach(function(key) {
//                console.debug(key, apps[i][key]);
//            })
//        }
        var app = apps.filter(e => e.package === appToUpdate || (e.shortcutId !== undefined && e.shortcutId === appToUpdate))[0]
        if (appGroupName !== undefined) {
            var customGroup = customGroups[appGroupName]
            app.customCategory = appGroupName
            // Add to group
            if (customGroup !== undefined && !customGroup.includes(appToUpdate)) {
                customGroup.push(appToUpdate)
            } else {
                customGroup = [appToUpdate]
            }
            customGroups[appGroupName] = customGroup
        } else {
            customGroup = customGroups[app.customCategory]
            appGroupName = app.customCategory
            delete app.customCategory
            // Remove from group
            if (customGroup !== undefined) {
                customGroup = customGroup.filter(element => element !== appToUpdate);
                if (customGroup.count > 0) {
                    customGroups[appGroupName] = customGroup
                } else {
                    delete customGroups[appGroupName]
                }
            }
        }

        var arrangementAssignments = settings.getArrangedGroups()
        delete arrangementAssignments[appLauncher.appIdentifier(app)]
        settings.setArrangedGroups(arrangementAssignments)
        updateCustomGroupedAppGrid(apps, customGroups)
    }

    function updateCustomGroup(oldGroupName, newGroupName) {
        console.debug("AppGrid | updateCustomGroup: " + oldGroupName + ", " + newGroupName)
        var customGroups = settings.getCustomGroups()
        var customGroup = customGroups[oldGroupName]
        var apps = appLauncher.getAllApps().concat(appLauncher.pinnedShortcuts)
        var arrangementAssignments = settings.getArrangedGroups()
        customGroup.forEach(function (item, index) {
            var app = apps.filter(e => e.package === item)[0]
            if (app !== undefined) {
                app.customCategory = newGroupName
                var itemId = appLauncher.appIdentifier(app)
                if (arrangementAssignments[itemId] && arrangementAssignments[itemId].key === "custom:" + oldGroupName) {
                    arrangementAssignments[itemId] = { "key": "custom:" + newGroupName, "label": newGroupName }
                }
            }
        })
        settings.setArrangedGroups(arrangementAssignments)
        customGroups[newGroupName] = customGroup
        delete customGroups[oldGroupName]
        updateCustomGroupedAppGrid(apps, customGroups)
    }

    function removeCustomGroup(appGroupName) {
        console.debug("AppGrid | removeCustomGroup: " + appGroupName)
        var customGroups = settings.getCustomGroups()
        var customGroup = customGroups[appGroupName]
        var apps = appLauncher.getAllApps().concat(appLauncher.pinnedShortcuts)
        var arrangementAssignments = settings.getArrangedGroups()
        customGroup.forEach(function (appPackage, index) {
            apps.forEach(function (app, index) {
                if (app.package === appPackage) {
                    delete app.customCategory
                    delete arrangementAssignments[appLauncher.appIdentifier(app)]
                }
            })
        })
        settings.setArrangedGroups(arrangementAssignments)
        delete customGroups[appGroupName]
        updateCustomGroupedAppGrid(apps, customGroups)
    }

    function updateCustomGroupedAppGrid(apps, updatedCustomGroups) {
        settings.setCustomGroups(updatedCustomGroups)

        for (var i = 0; i < appLauncher.appGroups.length; i++) {
            var appGroup = appLauncher.appGroups[i]
            appGroup.destroy()
        }

        console.debug("AppGrid | Number of apps: " + apps.length)

        var groupedApps = appLauncher.getGroupedAppsAndShortcuts(apps)
        appLauncher.appGroups = new Array
        appLauncher.createAppGroups(groupedApps)
    }

    Flickable {
        id: appLauncherFlickable
        anchors.fill: parent
        contentWidth: parent.width
        contentHeight: appLauncherColumn.height

        property bool searchPullDownTriggered: false

        onMovementStarted: searchPullDownTriggered = false
        onVerticalOvershootChanged: {
            if (mainView.useOneHandedOperation && moving && verticalOvershoot < -80) {
                searchPullDownTriggered = true
            }
        }
        onContentYChanged: {
            if (mainView.useOneHandedOperation && moving && contentY < originY - 80) {
                searchPullDownTriggered = true
            }
        }
        onMovementEnded: {
            if (mainView.useOneHandedOperation && (searchPullDownTriggered || contentY < originY - 80 || verticalOvershoot < -80)) {
                Qt.callLater(function() {
                    if (textInputField.activeFocus) {
                        textInputField.focus = false
                        Qt.inputMethod.hide()
                    } else {
                        textInputField.forceActiveFocus()
                        Qt.inputMethod.show()
                    }
                })
            }
            searchPullDownTriggered = false
        }

        Column {
            id: appLauncherColumn
            width: parent.width// - 2 * mainView.outerSpacing

            Label {
                id: headerTitle
                topPadding: mainView.innerSpacing * 2
                x: mainView.innerSpacing
                text: qsTr("Apps")
                font.pointSize: mainView.headerFontSize
                font.weight: Font.Black
            }

            TextField {
                id: headerTextField
                topPadding: mainView.componentSpacing
                bottomPadding: mainView.componentSpacing
                leftPadding: 0.0
                rightPadding: 0.0
                x: mainView.innerSpacing
                width: parent.width - mainView.innerSpacing * 2
                placeholderText: qsTr("Filter apps")
                color: mainView.fontColor
                placeholderTextColor: "darkgrey"
                font.pointSize: mainView.largeFontSize

                background: Rectangle {
                    color: "transparent"
                    border.color: "transparent"
                }

                Binding {
                    target: appLauncher
                    property: "textInput"
                    value: headerTextField.displayText.toLowerCase()
                }

                Binding {
                    target: appLauncher
                    property: "textInputField"
                    value: headerTextField
                }

                Button {
                    id: headerDeleteButton
                    text: "<font color='#808080'>×</font>"
                    font.pointSize: mainView.largeFontSize * 2
                    flat: true
                    topPadding: 0.0
                    anchors.top: parent.top
                    anchors.right: parent.right
                    visible: headerTextField.displayText !== ""

                    onClicked: {
                        headerTextField.text = ""
                        headerTextField.focus = false
                    }
                }
            }

            Row {
                visible: appLauncher.arrangingApps
                x: mainView.innerSpacing
                width: parent.width - mainView.innerSpacing * 2
                spacing: mainView.innerSpacing

                Label {
                    width: parent.width
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Press and hold, then drag apps")
                    color: mainView.fontColor
                    font.pointSize: mainView.mediumFontSize
                    wrapMode: Text.WordWrap
                }
            }

            Flow {
                id: arrangeGroupTargets
                visible: appLauncher.arrangingApps
                x: mainView.innerSpacing
                width: parent.width - mainView.innerSpacing * 2
                height: visible ? childrenRect.height : 0
                spacing: mainView.innerSpacing / 2

                Repeater {
                    id: arrangeGroupRepeater
                    model: appLauncher.appGroups.length

                    delegate: Button {
                        id: arrangeGroupChip
                        property var targetGroup: appLauncher.appGroups[index]
                        width: Math.min(implicitWidth + mainView.innerSpacing, arrangeGroupTargets.width)
                        height: 48
                        text: targetGroup ? targetGroup.groupLabel : ""
                        font.pointSize: mainView.smallFontSize
                        flat: true
                        scale: appLauncher.arrangeDropTargetIndex === index ? 1.06 : 1.0
                        Behavior on scale {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                        background: Rectangle {
                            color: appLauncher.arrangeDropTargetIndex === index ? mainView.accentColor : "transparent"
                            radius: height / 2
                            border.color: appLauncher.arrangeDropTargetIndex === index ? mainView.accentTextColor : Universal.foreground
                            opacity: appLauncher.arrangeDropTargetIndex === index ? 1.0 : 0.6
                        }
                        contentItem: Label {
                            text: arrangeGroupChip.text
                            color: appLauncher.arrangeDropTargetIndex === index ? mainView.accentTextColor : Universal.foreground
                            font: arrangeGroupChip.font
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                        onClicked: appLauncherColumn.showGroup(index)
                    }
                }
            }

            Component.onCompleted: {
                console.log("AppGrid | Column completed")
                AN.SystemDispatcher.dispatch("volla.launcher.getShortcuts", {})
                //AN.SystemDispatcher.dispatch("volla.launcher.appCountAction", {})
            }

            function showGroup(groupIndex) {
                console.log("AppGrid | Will show group " + groupIndex)
                appLauncher.selectedGroup = groupIndex
                for (var i = 0; i < appGroups.length; i++) {
                    var appGroup = appGroups[i]
                    appGroup.selectedGroupIndex = groupIndex
                }
            }

            function openAppContextMenu(app, gridCell, gridView) {
                appContextMenu.app = app
                appContextMenu.gridView = gridView
                appContextMenu.isPinnedShortcut = app.shortcutId !== undefined && app.shortcutId.length > 0
                appContextMenu.canBeDeleted = false
                appContextMenu.useCustomGroups = !(settings.useGroupedApps || settings.useCategories)
                if (appContextMenu.useCustomGroups) appContextMenu.createCustomGroupMenuItems()
                appContextMenu.popup(gridCell)
            }

            function moveAppToGroup(itemId, groupKey, groupLabel, targetItemId) {
                appLauncher.moveAppToGroup(itemId, groupKey, groupLabel, targetItemId)
            }

            function expandArrangeDropTarget(groupIndex) {
                appLauncher.expandArrangeDropTarget(groupIndex)
            }

            function endArrangeDrag() {
                appLauncher.endArrangeDrag()
            }

            function finishArrangeApps() {
                appLauncher.endArrangeDrag()
                appLauncher.arrangingApps = false
                for (var i = 0; i < appLauncher.appGroups.length; i++) {
                    appLauncher.appGroups[i].arrangingApps = false
                    appLauncher.appGroups[i].arrangeDropExpanded = false
                }
            }

            function closeAppContextMenu() {
               appContextMenu.dismiss()
            }

            function openGroupContextMenu(appGroup, groupButton, gridView) {
                groupContextMenu.appGroupName = appGroup.text
                groupContextMenu.appGridView = gridView
                groupContextMenu.popup(groupButton)
            }

            function beginArrangeApps() {
                appLauncher.arrangingApps = true
                for (var i = 0; i < appLauncher.appGroups.length; i++) {
                    appLauncher.appGroups[i].arrangingApps = true
                }
            }
        }
    }

    SequentialAnimation {
        running: appLauncher.arrangingApps
        loops: Animation.Infinite
        NumberAnimation {
            target: appLauncher
            property: "arrangeFloatProgress"
            from: 0
            to: 1
            duration: 900
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: appLauncher
            property: "arrangeFloatProgress"
            from: 1
            to: 0
            duration: 900
            easing.type: Easing.InOutSine
        }
        onStopped: appLauncher.arrangeFloatProgress = 0
    }

    Timer {
        id: arrangeGroupHoverTimer
        interval: 500
        repeat: false
        onTriggered: {
            var groupIndex = appLauncher.arrangePendingGroupIndex
            if (groupIndex >= 0 && appLauncher.arrangeDropTargetIndex === groupIndex) {
                appLauncher.expandArrangeDropTarget(groupIndex)
            }
        }
    }

    ShaderEffectSource {
        id: arrangeDragPreview
        z: 102
        visible: appLauncher.arrangeDragActive && appLauncher.arrangeDragSourceItem !== null
        sourceItem: appLauncher.arrangeDragSourceItem
        live: visible
        hideSource: visible
        recursive: true
        format: ShaderEffectSource.RGBA
        width: sourceItem ? sourceItem.width : 0
        height: sourceItem ? sourceItem.height : 0
        x: appLauncher.arrangeDragX - appLauncher.arrangeDragOffsetX
        y: appLauncher.arrangeDragY - appLauncher.arrangeDragOffsetY
        smooth: true
    }

    Item {
        id: arrangeDock
        visible: appLauncher.arrangingApps
        z: 101
        width: arrangeDockButtons.implicitWidth + mainView.innerSpacing
        height: arrangeDockButtons.implicitHeight + mainView.innerSpacing
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: mainView.innerSpacing * 2

        DropShadow {
            anchors.fill: arrangeDockBackground
            horizontalOffset: 0
            verticalOffset: 4
            radius: 14
            samples: 29
            color: "#66000000"
            source: arrangeDockBackground
        }

        Rectangle {
            id: arrangeDockBackground
            anchors.fill: parent
            radius: height / 2
            color: Universal.background
            border.color: Qt.rgba(Universal.foreground.r, Universal.foreground.g,
                                  Universal.foreground.b, 0.15)
        }

        Row {
            id: arrangeDockButtons
            anchors.centerIn: parent
            spacing: mainView.innerSpacing

            Button {
                id: createGroupButton
                width: 56
                height: 56
                padding: 0
                flat: true
                Accessible.name: qsTr("Create app group")
                contentItem: Label {
                    text: "+"
                    color: mainView.accentTextColor
                    font.pointSize: mainView.headerFontSize * 1.2
                    font.weight: Font.Light
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: mainView.accentColor
                    radius: width / 2
                }
                onClicked: {
                    groupDialog.app = null
                    groupDialog.groupName = ""
                    groupDialog.createEmptyGroup = true
                    groupDialog.open()
                }
            }

            Button {
                id: alphabetizeButton
                text: qsTr("Arrange alphabetically")
                font.pointSize: mainView.smallFontSize
                height: 56
                padding: mainView.innerSpacing
                flat: true
                background: Rectangle {
                    color: "transparent"
                    border.color: "transparent"
                }
                onClicked: appLauncher.arrangeAlphabetically()
            }

            Button {
                id: finishArrangeButton
                width: 56
                height: 56
                padding: 0
                flat: true
                Accessible.name: qsTr("Done arranging apps")
                contentItem: Canvas {
                    id: finishCheck
                    anchors.fill: parent
                    onPaint: {
                        var context = getContext("2d")
                        context.clearRect(0, 0, width, height)
                        context.strokeStyle = mainView.accentTextColor.toString()
                        context.lineWidth = width * 0.075
                        context.lineCap = "round"
                        context.lineJoin = "round"
                        context.beginPath()
                        context.moveTo(width * 0.29, height * 0.52)
                        context.lineTo(width * 0.43, height * 0.66)
                        context.lineTo(width * 0.72, height * 0.35)
                        context.stroke()
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                }
                background: Rectangle {
                    color: mainView.accentColor
                    radius: width / 2
                }
                onClicked: appLauncherColumn.finishArrangeApps()
            }
        }
    }

    Menu {
        id: appContextMenu
        topPadding: mainView.innerSpacing / 2
        bottomPadding: mainView.innerSpacing / 2

        property double menuWidth: 250
        property var app: new Object
        property var gridView
        property var customGroupMenuItems: new Array
        property bool isPinnedShortcut: false
        property bool canBeDeleted: false
        property bool useCustomGroups: false
        property int menuItemHeight: 40

        onAppChanged: {
            if (app !== undefined && app !== null) console.debug("AppGrid | App of context menu: " + appContextMenu.app.itemId)
            else console.debug("AppGrid | App of context menu: " + appContextMenu.app)
//            Object.keys(app).forEach(function(key) {
//                console.debug(key, app[key]);
//            })
            implicitHeight: addShortCutItem.height  + arrangeAppsItem.height + removeAppItem.height  + removePinnedShortcutItem.height
                            + addToNewGroupItem.height + removeFromGroupItem.height + enableCustomGroupsItem.height + mainView.innerSpacing
        }

        background: Rectangle {
            implicitWidth: appContextMenu.menuWidth
            color: mainView.accentColor
            radius: mainView.innerSpacing
        }

        MenuItem {
            id: addShortCutItem
            anchors.margins: mainView.innerSpacing
            text: qsTr("Add to shortcuts")
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: appContextMenu.menuWidth
                text: addShortCutItem.text
                font: addShortCutItem.font
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                console.log("AppGrid | App " + appContextMenu.app["label"] + " selected for shortcuts");
                appContextMenu.gridView.currentIndex = -1
                if (appContextMenu.app.shortcutId !== undefined && appContextMenu.app.shortcutId.length > 0) {
                    console.debug("AbbGrid | ShortcutId: " + appContextMenu.app.shortcutId + ", " + appContextMenu.app.package)
                    var appId = appContextMenu.app.shortcutId + "|" + appContextMenu.app.package
                    var shortcut = {"id": appId, "name": qsTr("Open") + " " + appContextMenu.app.label,  "activated": true}
                } else {
                    appId = appContextMenu.app.isCloned ? appContextMenu.app.package + "|" + appContextMenu.app.className + "|" + appContextMenu.app.userHandle
                                                        : appContextMenu.app.package
                    shortcut = appContextMenu.app.isCloned ? {"id": appId, "name": qsTr("Open") + " " + appContextMenu.app.label + " 2", "activated": true}
                                                           : {"id": appId, "name": qsTr("Open") + " " + appContextMenu.app.label, "activated": true}
                }
                mainView.updateAction(appId, true, mainView.settingsAction.CREATE, shortcut )
            }
        }
        MenuItem {
            id: arrangeAppsItem
            anchors.margins: mainView.innerSpacing
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width:appContextMenu.menuWidth
                text: qsTr("Arrange apps")
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                appContextMenu.gridView.currentIndex = -1
                appContextMenu.dismiss()
                appLauncherColumn.beginArrangeApps()
            }
        }
        MenuItem {
            id: removeAppItem
            anchors.margins: mainView.innerSpacing
            height: removeAppItem.visible ? appContextMenu.menuItemHeight : 0
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: appContextMenu.menuWidth
                text: qsTr("Remove App")
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            visible: appContextMenu.canBeDeleted
            onClicked: {
                    AN.SystemDispatcher.dispatch("volla.launcher.deleteAppAction", {"appId":appContextMenu.app["package"]})
            }
        }
        MenuItem {
            id: removePinnedShortcutItem
            anchors.margins: mainView.innerSpacing
            height: removePinnedShortcutItem.visible ? appContextMenu.menuItemHeight : 0
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: appContextMenu.menuWidth
                text: qsTr("Remove Bookmark")
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            visible: appContextMenu.isPinnedShortcut
            onClicked: {
                console.log("AppGrid | App " + appContextMenu.app.shortcutId + " selected to remove a shortcut");
                appContextMenu.gridView.currentIndex = -1
                var shortcutId = appContextMenu.app["itemId"]
                for (var i = 0; i < appLauncher.appGroups.length; i++) {
                    var appGroup = appLauncher.appGroups[i]
                    appGroup.removePinnedShortcut(shortcutId)
                }
                AN.SystemDispatcher.dispatch("volla.launcher.removeShortcut", {"shortcutId": shortcutId})
                disabledPinnedShortcuts.disableShortcut(shortcutId)
            }
        }
        MenuItem {
            id: addToNewGroupItem
            visible: appContextMenu.useCustomGroups
            anchors.margins: mainView.innerSpacing
            height: addToNewGroupItem.visible ? appContextMenu.menuItemHeight : 0
            text: qsTr("Add to new group")
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: appContextMenu.menuWidth
                text: addToNewGroupItem.text
                font: addToNewGroupItem.font
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                groupDialog.app = appContextMenu.app
                groupDialog.createEmptyGroup = false
                groupDialog.open()
            }
        }
        MenuItem {
            id: removeFromGroupItem
            visible: appContextMenu.useCustomGroups && appContextMenu.app !== null && appContextMenu.app.customCategory !== undefined
            anchors.margins: mainView.innerSpacing
            height: removeFromGroupItem.visible ? appContextMenu.menuItemHeight : 0
            text: qsTr("Remove from group")
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: appContextMenu.menuWidth
                text: removeFromGroupItem.text
                font: removeFromGroupItem.font
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                appLauncher.updateCustomGroupOfApp(appContextMenu.app.package)
            }
        }
        MenuItem {
            id: enableCustomGroupsItem
            visible: !appContextMenu.useCustomGroups
            anchors.margins: mainView.innerSpacing
            height: enableCustomGroupsItem.visible ? enableCustomGroupsItem.implicitHeight : 0
            text: qsTr("Use custom groups")
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                id: enableCustomGroupsItemLabel
                width: appContextMenu.menuWidth
                text: enableCustomGroupsItem.text
                font: enableCustomGroupsItem.font
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                console.log("AppGrid | Enable custom groups");
                settings.useGroupedApps = false
                settings.useCategories = false
                settings.sync()
                var apps = getAllApps()
                appLauncher.destroyAppGroups()
                appLauncher.selectedGroup = 0
                appLauncher.createAppGroups(getGroupedAppsAndShortcuts(apps))
            }
        }

        onAboutToShow: {
            AN.SystemDispatcher.dispatch("volla.launcher.canDeleteAppAction", {"appId": appContextMenu.app["package"]})
            enableCustomGroupsItem.height = !appContextMenu.useCustomGroups ? Math.max(enableCustomGroupsItem.implicitHeight) : 0
        }

        onAboutToHide: {
            for (var i = 0; i < customGroupMenuItems.length; i++) {
                var customGroupMenuItem = customGroupMenuItems[i]
                appContextMenu.removeItem(customGroupMenuItem)
                customGroupMenuItem.destroy()
            }
            customGroupMenuItems = new Array
        }

        function createCustomGroupMenuItems() {
            var customGroups = settings.getCustomGroups()

            console.debug("AppGrid | Categories: " + JSON.stringify(customGroups))
            if (Object.keys(customGroups).indexOf(favoritsLabel) === -1) customGroups[favoritsLabel] = new Array

            Object.keys(customGroups).forEach(key => {
                console.log("AppGrid | createCustomGroupMenuItems: Create custom group " + key)
                var component = Qt.createComponent("/AppGridMenuItem.qml", appContextMenu)
                var appId = app.shortcutId !== undefined ? app.shortcutId : app.package
                var properties = { "height": appContextMenu.menuItemHeight, "innerSpacing" : mainView.innerSpacing,
                                   "labelPointSize" : appLauncher.labelPointSize, "labelWidth" : appContextMenu.menuWidth,
                                   "fontFamilyName": regularFont.name, "appId" : appId, "appGroup" : key, "appLauncher": appLauncher}
                var object = component.createObject(appContextMenu, properties)
                appContextMenu.addItem(object)
                console.log("AppGrid | createCustomGroupMenuItems: Menu items " + appContextMenu.count)
                customGroupMenuItems.push(object)
            });
        }
   }

    Menu {
        id: groupContextMenu
        implicitHeight: removeMenuItem.height + editMenuItem.height + mainView.innerSpacing
        topPadding: mainView.innerSpacing / 2

        background: Rectangle {
            implicitWidth: appContextMenu.menuWidth
            color: mainView.accentColor
            radius: mainView.innerSpacing
        }

        property var appGroupName
        property var appGridView

        MenuItem {
            id: removeMenuItem
            anchors.margins: mainView.innerSpacing
            text: qsTr("Remove group")
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: removeMenuItem.menuWidth
                text: removeMenuItem.text
                font: removeMenuItem.font
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                console.log("AppGrid | Remove group " + groupContextMenu.appGroupName);
                appLauncher.removeCustomGroup(groupContextMenu.appGroupName)
            }
        }
        MenuItem {
            id: editMenuItem
            anchors.margins: mainView.innerSpacing
            text: qsTr("Edit groupname")
            font.pointSize: appLauncher.labelPointSize
            contentItem: Label {
                width: editMenuItem.menuWidth
                text: editMenuItem.text
                font: editMenuItem.font
                horizontalAlignment: Text.AlignHCenter
            }
            background: Rectangle {
                anchors.fill: parent
                color: "transparent"
            }
            onClicked: {
                console.log("AppGrid | Edit group " + groupContextMenu.appGroupName);
                groupDialog.groupName = groupContextMenu.appGroupName
                groupDialog.createEmptyGroup = false
                groupDialog.open()
            }
        }
    }

    Dialog {
        id: groupDialog

        anchors.centerIn: parent
        width: parent.width - mainView.innerSpacing * 4
        modal: true
        dim: false

        property var app
        property var backgroundColor: "#292929"
        property string groupName: ""
        property bool createEmptyGroup: false

        onAboutToShow: {
            groupDialog.backgroundColor = mainView.fontColor.toString() === "white" || mainView.fontColor.toString() === "#ffffff"
                    ? "#292929" : "#CCCCCC"
        }

        onGroupNameChanged: {
            groupNameField.text = groupName
        }
        onClosed: groupDialog.createEmptyGroup = false

        background: Rectangle {
            anchors.fill: parent
            color: groupDialog.backgroundColor
            border.color: "transparent"
            radius: mainView.innerSpacing / 2
        }

        enter: Transition {
             NumberAnimation { property: "opacity"; from: 0.0; to: 1.0 }
        }

        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1.0; to: 0.0 }
        }

        contentItem: Column {
            id: groupDialogColumn

            Label {
                id: dialogTitle
                text: qsTr("Group name")
                color: mainView.fontColor
                font.pointSize: mainView.mediumFontSize
                bottomPadding: mainView.innerSpacing
                background: Rectangle {
                    color: "transparent"
                    border.color: "transparent"
                }
            }

            TextField {
                id: groupNameField
                width: parent.width
                color: mainView.fontColor
                maximumLength: 80
                wrapMode: Text.NoWrap
                placeholderText: qsTr("Enter a group name")
                placeholderTextColor: "darkgrey"
                font.pointSize: mainView.mediumFontSize
                background: Rectangle {
                    color: mainView.fontColor.toString() === "white" || mainView.fontColor.toString() === "#ffffff"
                           ? "black" : "white"
                    border.color: "transparent"
                }
            }

            Row {
                width: parent.width
                topPadding: mainView.innerSpacing
                spacing: mainView.innerSpacing

                Button {
                    id: cancelButton
                    flat: true
                    padding: mainView.innerSpacing / 2
                    width: parent.width / 2 - mainView.innerSpacing / 2
                    text: qsTr("Cancel")

                    contentItem: Text {
                        text: cancelButton.text
                        color: mainView.fontColor
                        font.pointSize: mainView.mediumFontSize
                        horizontalAlignment: Text.AlignHCenter
                    }

                    background: Rectangle {
                        color: "transparent"
                        border.color: "gray"
                    }

                    onClicked: {
                        groupDialog.close()
                        groupNameField.text = ""
                    }
                }

                Button {
                    id: okButton
                    width: parent.width / 2 - mainView.innerSpacing / 2
                    padding: mainView.innerSpacing / 2
                    flat: true
                    text: qsTr("Ok")

                    contentItem: Text {
                        text: okButton.text
                        color: mainView.fontColor
                        font.pointSize: mainView.mediumFontSize
                        horizontalAlignment: Text.AlignHCenter
                    }

                    background: Rectangle {
                        color: "transparent"
                        border.color: "gray"
                    }

                    onClicked: {
                        if (groupNameField.text.trim().length > 0) {
                            if (groupDialog.createEmptyGroup) {
                                if (!appLauncher.createEmptyCustomGroup(groupNameField.text.trim())) return
                            } else if (groupDialog.groupName.length === 0) {
                                appLauncher.updateCustomGroupOfApp(groupDialog.app.package, groupNameField.text.trim())
                            } else {
                                appLauncher.updateCustomGroup(groupDialog.groupName, groupNameField.text.trim())
                            }
                            groupDialog.createEmptyGroup = false
                            groupDialog.close()
                            groupNameField.text = ""
                        } else {
                            mainView.showToast(qsTr("Group name must have at least one character."))
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: AN.SystemDispatcher
        onDispatched: {
            if (type === "volla.launcher.appCountResponse") {
                if (message["appCount"] !== settings.appCount) {
                    console.log("AppGrid | Number of apps: " + message["appCount"] + ", " + settings.appCount)
                    settings.appCount = message["appCount"]
                    mainView.updateSpinner(true)
                    AN.SystemDispatcher.dispatch("volla.launcher.appAction", new Object)
                } else if (new Date().valueOf() - settings.lastAppCountCheck > 3600000) {
                    console.debug("AppGrid | Will update statistics")
                    AN.SystemDispatcher.dispatch("volla.launcher.appAction", new Object)
                } else if (settings.appCount !== appLauncher.getAllApps().length) {
                    var appsString = appsCache.readPrivate()
                    if (appsString.length > 0) {
                        console.debug("AppLauncher | Will read app cache")
                        var appsArray = JSON.parse(appsString)
                        // Workaround for update to release 4 with cloned app support
                        for (var app in appsArray) {
                            if (app.isCloned === undefined) app.isCloned = false
                        }
                        var groupedApps = appLauncher.getGroupedAppsAndShortcuts(appsArray)
                        appLauncher.destroyAppGroups()
                        appLauncher.createAppGroups(groupedApps)
                        // Reflect different OS versions and devices
                        mainView.checkDefaultApps(appsArray)
                        // Check default phone app
                        AN.SystemDispatcher.dispatch("volla.launcher.checkPhoneAppAction", new Object)
                    } else {
                        console.log("AppLauncher | Need to retrieve apps from system")
                        mainView.updateSpinner(true)
                        AN.SystemDispatcher.dispatch("volla.launcher.appAction", new Object)
                    }
                } else {
                    console.debug("AppLauncher | Will check default phone app")
                    AN.SystemDispatcher.dispatch("volla.launcher.checkPhoneAppAction", new Object)
                }
            } else if (type === "volla.launcher.appResponse") {
                console.log("AppGrid | " + message["appsCount"] + " app infos received")
                if (settings.sync) {
                    settings.sync()
                }
                settings.lastAppCountCheck = new Date().valueOf()
                console.log("App Launcher | Did store apps: " + appsCache.writePrivate(JSON.stringify(message["apps"])))
                groupedApps = appLauncher.getGroupedAppsAndShortcuts(message["apps"])
                if (appLauncher.appGroups.length !== groupedApps.length) {
                    for (var i = 0; i < appLauncher.appGroups.length; i++) {
                        var appGroup = appLauncher.appGroups[i]
                        appGroup.destroy()
                    }
                    appLauncher.appGroups = new Array
                    appLauncher.createAppGroups(groupedApps)
                } else {
                    for (i = 0; i < appLauncher.appGroups.length; i++) {
                        var appGroup = appLauncher.appGroups[i]
                        appGroup.apps = groupedApps[i]["apps"]
                    }
                }
                mainView.updateSpinner(false)
                mainView.checkDefaultApps(message["apps"])
            } else if (type === "volla.launcher.receivedShortcut") {
                console.log("AppGrid | New pinned shortcut: " + message["shortcutId"])

                var shortcut = {"shortcutId": message["shortcutId"],
                                "package": message["package"],
                                "label": message["label"],
                                "icon": message["icon"] }

                if (shortcut["shortcutId"] === undefined) {
                    mainView.showToast("ERROR: Undefined shortcut id")
                    return
                }
                if (shortcut["icon"] === undefined) {
                    mainView.showToast("ERROR: Undefined shortcut icon")
                    return
                }

                var disabledShortcutIds = disabledPinnedShortcuts.getShortcutIds()

                i = disabledShortcutIds.indexOf(shortcut["shortcutId"])
                if (i >= 0) {
                    disabledShortcutIds.splice(i, 1)
                    disabledPinnedShortcuts.saveShortcutIds(disabledShortcutIds)
                }

                var isExistingShortcut = appLauncher.pinnedShortcuts.some( function(app) {
                    return app.shorcutId !== undefined && app.shortcutId === message.shortcutId && app.package === message.package
                })
                if (!isExistingShortcut) {
                    mainView.showToast(qsTr("New pinned shortcut") + ": " + message["label"])
                    appLauncher.pinnedShortcuts.push(shortcut)
                    appGroup = appGroups[0]
                    if (appGroup !== undefined) {
                        appGroup.pinnedShortcuts = appLauncher.pinnedShortcuts
                    }
                } else {
                    mainView.showToast(qsTr("Pinned shortcut already exists") + ": " + message["label"])
                }
            } else if (type === "volla.launcher.gotShortcuts") {
                console.log("AppGrid | Pinned shortcuts received: " + message["pinnedShortcuts"].length)
                if (message["pinnedShortcuts"].length > 0) {
                    disabledShortcutIds = disabledPinnedShortcuts.getShortcutIds()
                    console.debug("AppGrid | Disabled shortcuts " + disabledShortcutIds.length)
                    var pinnedShortcuts = new Array
                    for (i = 0; i < message["pinnedShortcuts"].length; i++) {
                        shortcut = message["pinnedShortcuts"][i]
                        if (disabledShortcutIds.indexOf(shortcut["shortcutId"]) < 0) {
                            pinnedShortcuts.push(shortcut)
                        }
                    }
                    appLauncher.pinnedShortcuts = pinnedShortcuts
                    if (settings.useGroupedApps || settings.useCategories) {
                        appGroup = appGroups[0]
                        if (appGroup !== undefined) {
                            appGroup.pinnedShortcuts = appLauncher.pinnedShortcuts
                        }
                    } else {
                        updateCustomGroupedAppGrid(getAllApps(), settings.getCustomGroups())
                    }


                }
            } else if (type === "volla.launcher.checkPhoneAppResponse") {
                console.log("AppGrid | Default phone app received: " + message["phoneApp"])
                getAllApps()
                var index = getAllApps().findIndex( element => {
                    if (element.package === "com.android.dialer") {
                        return true;
                    }
                })
                if (index > -1 && "com.android.dialer" === message["phoneApp"]) {
                    console.debug("AppGrid | Will update apps")
                    AN.SystemDispatcher.dispatch("volla.launcher.appAction", new Object)
                }
            } else if (type === "volla.launcher.canDeleteAppResponce") {
               appContextMenu.canBeDeleted = message["canDeleteApp"]
            }
        }
    }

    Settings {
        id: settings
        property bool useColoredIcons: false
        property bool useGroupedApps: true
        property bool useCategories: false
        property bool showAppNames: true
        property string appOrder: ""
        property string arrangedGroups: ""
        property int appCount: 0
        property double lastAppCountCheck: 0.0
        property string customGroups: ""

        onUseCategoriesChanged: {
            if (!useCategories) {

            }
        }

        function getCustomGroups() {
            if (settings.customGroups !== undefined && settings.customGroups.length > 0) {
                return JSON.parse(settings.customGroups)
            } else {
                return new Object
            }
        }

        function setCustomGroups(updatedCustomGroups) {
            settings.customGroups = JSON.stringify(updatedCustomGroups)
            settings.sync()
        }

        function getAppOrder() {
            return settings.appOrder.length > 0 ? JSON.parse(settings.appOrder) : []
        }

        function setAppOrder(updatedAppOrder) {
            settings.appOrder = JSON.stringify(updatedAppOrder)
        }

        function getArrangedGroups() {
            return settings.arrangedGroups.length > 0 ? JSON.parse(settings.arrangedGroups) : ({})
        }

        function setArrangedGroups(updatedArrangedGroups) {
            settings.arrangedGroups = JSON.stringify(updatedArrangedGroups)
        }
    }

    FileIO {
        id: disabledPinnedShortcuts
        source: "dusabledShorcuts.json"
        onError: {
            console.log("AppGrid | Disabled shortcuts store error: " + msg)
        }
        function getShortcutIds() {
            var shortcutIds = readPrivate()
            if (shortcutIds !== undefined && shortcutIds.length > 0) {
                return JSON.parse(shortcutIds)
            } else {
                return new Array
            }
        }
        function saveShortcutIds(shortcutIds) {
            writePrivate(JSON.stringify(shortcutIds))
        }
        function disableShortcut(shortcutId) {
            var shortcutIds = readPrivate()
            if (shortcutIds !== undefined && shortcutIds.length > 0) {
                shortcutIds = JSON.parse(shortcutIds)
            } else {
                shortcutIds = new Array
            }
            shortcutIds.push(shortcutId)
            saveShortcutIds(shortcutIds)
        }
    }

    FileIO {
        id: appsCache
        source: "apps.json"
        onError: {
            console.log("AppLaunchr | Apps cache error: " + msg)
        }
    }
}
