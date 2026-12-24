WorkerScript.onMessage = function(message) {
    var apps = message.apps
    var labelMap = message.labelMap

    apps.forEach(function(app, i) {
        apps[i].label = app.package in labelMap && app.shortcutId === undefined
                ? qsTr(labelMap[app.package]) : app.label
        apps[i].itemId = app.shortcutId !== undefined && app.shortcutId.length > 0
                ? app.shortcutId : app.appId !== undefined && app.appId.length > 0
                ? app.appId : app.package
    })

    var appOrder = message.appOrder || []
    var orderIndex = {}
    appOrder.forEach(function(itemId, index) {
        orderIndex[itemId] = index
    })

    apps.sort(function(a, b) {
        var aOrder = orderIndex[a.itemId]
        var bOrder = orderIndex[b.itemId]
        if (aOrder !== undefined || bOrder !== undefined) {
            if (aOrder === undefined) return 1
            if (bOrder === undefined) return -1
            if (aOrder !== bOrder) return aOrder - bOrder
        }
        if (a.label.toLowerCase() < b.label.toLowerCase())
            return -1;
        if (a.label.toLowerCase() > b.label.toLowerCase())
            return 1
        return 0
    })

    var model = message.model
    var text = message.text
    var filteredGridDict = new Object
    var filteredGridItem
    var gridItem
    var found
    var i

    // filter model
    for (i = 0; i < apps.length; i++) {
        filteredGridItem = apps[i]
        var modelItemName = apps[i].label
        var modelItemId = apps[i].itemId
        if (text.length === 0 || modelItemName.toLowerCase().includes(text.toLowerCase())) {
            filteredGridDict[modelItemId] = filteredGridItem
        }
    }

    var existingGridDict = new Object
    for (i = 0; i < model.count; ++i) {
        modelItemId = model.get(i).itemId
        existingGridDict[modelItemId] = true
    }

    // remove items no longer in filtered set
    i = 0
    while (i < model.count) {
        modelItemId = model.get(i).itemId
        found = filteredGridDict.hasOwnProperty(modelItemId)
        if (!found) {
            console.debug("AppScript | Remove " + modelItemId)
            model.remove(i)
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
            model.append(filteredGridItem)
        }
    })

    model.sync()

    WorkerScript.sendMessage( { 'apps': apps } )
}
