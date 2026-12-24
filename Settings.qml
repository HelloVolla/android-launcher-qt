import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.Controls 2.5
import QtQuick.Controls.Styles 1.4
import QtQuick.Controls.Universal 2.12
import QtGraphicalEffects 1.12
import Qt.labs.settings 1.0
import AndroidNative 1.0 as AN

LauncherPage {
    id: settingsPage
    anchors.fill: parent
    topPadding: mainView.innerSpacing

    function updateAvailablePlugins() {
        pluginSettingsItemColumn.loadAvailablePlugins()
    }

    Flickable {
        anchors.fill: parent
        contentWidth: parent.width
        contentHeight: settingsColumn.height

        Column {
            id: settingsColumn
            width: parent.width

            function closeAllItemsExcept(item) {
                if (item !== newsSettingsItemColumn && newsSettingsItemColumn.newsCheckboxes.length > 0) {
                    newsSettingsItemColumn.menuState = false
                    newsSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== sourceSettingsItemColumn && sourceSettingsItemColumn.checkboxes.length > 0) {
                    sourceSettingsItemColumn.menuState = false
                    sourceSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== shortcutSettingsItemColumn && shortcutSettingsItemColumn.checkboxes.length > 0) {
                    shortcutSettingsItemColumn.menuState = false
                    shortcutSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== searchSettingsItemColumn && searchSettingsItemColumn.checkboxes.length > 0) {
                    searchSettingsItemColumn.menuState = false
                    searchSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== designSettingsItemColumn && designSettingsItemColumn.checkboxes.length > 0) {
                    designSettingsItemColumn.menuState = false
                    designSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== pluginSettingsItemColumn && pluginSettingsItemColumn.checkboxes.length > 0) {
                    pluginSettingsItemColumn.menuState = false
                    pluginSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== widgetsSettingsItemColumn && widgetsSettingsItemColumn.checkboxes.length > 0) {
                    widgetsSettingsItemColumn.menuState = false
                    widgetsSettingsItemColumn.destroyCheckboxes()
                }
                if (item !== resetSettingsItemColumn && resetSettingsItemColumn.menuState) {
                    resetSettingsItemColumn.menuState = false
                }
            }

            Label {
                id: headerLabel
                padding: mainView.innerSpacing
                width: parent.width - 2 * mainView.innerSpacing
                text: qsTr("Settings")
                font.family: regularFont.name
                font.pointSize: mainView.headerFontSize
                font.weight: Font.Black
                bottomPadding: mainView.innerSpacing
            }

            MouseArea {
                id: themeSettingsItem
                width: parent.width
                implicitHeight: themeSettingsItemColumn.height
                preventStealing: true

                property var selectedMenuItem: themeSettingsItemTitle
                property bool menuState: false
                property double labelOpacity: 0.0

                Column {
                    id: themeSettingsItemColumn
                    width: parent.width

                    Label {
                        id: themeSettingsItemTitle


                        padding: mainView.innerSpacing
                        width: parent.width
                        text: qsTr("Dark Mode")
                        font.family: regularFont.name
                        font.pointSize: mainView.largeFontSize
                        font.weight: themeSettingsItem.menuState ? Font.Black : Font.Normal
                        color: themeSettingsItem.menuState ? "white" : Universal.foreground
                        background: Rectangle {
                            anchors.fill: parent
                            color: themeSettingsItem.menuState === true ? mainView.accentColor : "transparent"
                        }

                        Component.onCompleted: {
                            switch (themeSettings.theme) {
                            case mainView.theme.Dark:
                                text = qsTr("Dark Mode")
                                break
                            case mainView.theme.Light:
                                text = qsTr("Light Mode")
                                break
                            case mainView.theme.DarkTranslucent:
                                text = qsTr("Dark Translucent Mode")
                                break
                            case mainView.theme.LightTranslucent:
                                text = qsTr("Light Translucent Mode")
                                break
                            default:
                                console.log("Settings | Unknown theme selected: " + mainView.theme)
                            }
                        }

                    }
                    HighlightButton {
                        id: darkModeOption

                        property var theme: mainView.theme.Dark

                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing
                        width: parent.width
                        visible: themeSettingsItem.menuState
                        text: qsTr("Dark Mode")
                        boldText: themeSettingsItem.selectedMenuItem === darkModeOption
                        textColor: themeSettingsItem.menuState ? mainView.accentTextColor : "white"
                        textOpacity: themeSettingsItem.labelOpacity
                        backgroundColor: themeSettingsItem.menuState ? mainView.accentColor : "transparent"
                        font.family: regularFont.name
                        fontPointSize: mainView.mediumFontSize
                    }
                    HighlightButton {
                        id: lightModeOption

                        property var theme: mainView.theme.Light

                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing
                        width: parent.width
                        visible: themeSettingsItem.menuState
                        text: qsTr("Light Mode")
                        boldText: themeSettingsItem.selectedMenuItem === lightModeOption
                        textColor: themeSettingsItem.menuState ? mainView.accentTextColor : "white"
                        textOpacity: themeSettingsItem.labelOpacity
                        backgroundColor: themeSettingsItem.menuState ? mainView.accentColor : "transparent"
                        font.family: regularFont.name
                        fontPointSize: mainView.mediumFontSize
                    }
                    HighlightButton {
                        id: darkTranslucentModeOption

                        property var theme: mainView.theme.DarkTranslucent

                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing
                        width: parent.width
                        visible: themeSettingsItem.menuState
                        text: qsTr("Dark Translucent Mode")
                        boldText: themeSettingsItem.selectedMenuItem === darkTranslucentModeOption
                        textColor: themeSettingsItem.menuState ? mainView.accentTextColor : "white"
                        textOpacity: themeSettingsItem.labelOpacity
                        backgroundColor: themeSettingsItem.menuState ? mainView.accentColor : "transparent"
                        font.family: regularFont.name
                        fontPointSize: mainView.mediumFontSize
                    }
                    HighlightButton {
                        id: lightTranslucentModeOption

                        property var theme: mainView.theme.LightTranslucent

                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing * 2
                        width: parent.width
                        visible: themeSettingsItem.menuState
                        text: qsTr("Light Translucent Mode")
                        boldText: themeSettingsItem.selectedMenuItem === lightTranslucentModeOption
                        textColor: themeSettingsItem.menuState ? mainView.accentTextColor : "white"
                        textOpacity: themeSettingsItem.labelOpacity
                        backgroundColor: themeSettingsItem.menuState ? mainView.accentColor : "transparent"
                        fontPointSize: mainView.mediumFontSize
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.
                        onRunningChanged: {
                            if (!running && themeSettingsItem.menuState) {
                                themeSettingsItem.labelOpacity = 1.0
                            } else if (running && !themeSettingsItem.menuState) {
                                themeSettingsItem.labelOpacity = 0.0
                            }
                        }
                    }
                }

                Behavior on labelOpacity {
                    NumberAnimation {
                        duration: 250
                    }
                }

                onEntered: {
                    console.log("Settings | mouse entered")
                    preventStealing = !preventStealing
                    menuState = true
                }
                onCanceled: {
                    console.log("Settings | mouse cancelled")
                    preventStealing = !preventStealing
                    menuState = false
                    executeSelection()
                }
                onExited: {
                    console.log("Settings | mouse exited")
                    preventStealing = !preventStealing
                    menuState = false
                    executeSelection()
                }
                onMouseYChanged: {
                    var firstPoint = mapFromItem(darkModeOption, 0, 0)
                    var secondPoint = mapFromItem(lightModeOption, 0, 0)
                    var thirdPoint = mapFromItem(darkTranslucentModeOption, 0, 0)
                    var forthPoint = mapFromItem(lightTranslucentModeOption, 0, 0)
                    if(firstPoint.y === 0){
                        firstPoint.y = firstPoint.y+darkModeOption.height
                    }
                    if(secondPoint.y === 0){
                        secondPoint.y = firstPoint.y+lightModeOption.height
                    }
                    if(thirdPoint.y === 0){
                        thirdPoint.y = secondPoint.y+darkModeOption.height
                    }
                    if(forthPoint.y === 0){
                        forthPoint.y = thirdPoint.y+darkModeOption.height
                    }

                    var selectedItem

                    if (mouseY > firstPoint.y && mouseY < firstPoint.y + darkModeOption.height) {
                        selectedItem = darkModeOption
                    } else if (mouseY > secondPoint.y && mouseY < secondPoint.y + lightModeOption.height) {
                        selectedItem = lightModeOption
                    } else if (mouseY > thirdPoint.y && mouseY < thirdPoint.y + darkTranslucentModeOption.height) {
                        selectedItem = darkTranslucentModeOption
                    } else if (mouseY > forthPoint.y && mouseY < forthPoint.y + lightTranslucentModeOption.height) {
                        selectedItem = lightTranslucentModeOption
                    }else {
                        selectedItem = themeSettingsItemTitle
                    }
                    if (selectedMenuItem !== selectedItem) {
                        selectedMenuItem = selectedItem
                        if (selectedMenuItem !== themeSettingsItemTitle && mainView.useVibration) {
                            AN.SystemDispatcher.dispatch("volla.launcher.vibrationAction", {"duration": mainView.vibrationDuration})
                        }
                    }
                }

                function executeSelection() {
                    console.log("Settings | Current mode: " + Universal.theme + ", " + themeSettings.theme)
                    console.log("Settings | Execute mode selection: " + selectedMenuItem.text + ", " + selectedMenuItem.theme)
                    if (themeSettings.theme !== selectedMenuItem.theme && selectedMenuItem !== themeSettingsItemTitle) {
                        themeSettingsItemTitle.text = selectedMenuItem.text
                        themeSettings.theme = selectedMenuItem.theme

                        if (themeSettings.sync) {
                            themeSettings.sync()
                        }

                        switch (themeSettings.theme) {
                            case mainView.theme.Dark:
                                console.log("Setting | Enable dark mode")
                                mainView.switchTheme(mainView.theme.Dark, !designSettings.keepLockscreenWallpaper)
                                break
                            case mainView.theme.Light:
                                console.log("Setting | Enable light mode")
                                mainView.switchTheme(mainView.theme.Light, !designSettings.keepLockscreenWallpaper)
                                break
                            case mainView.theme.DarkTranslucent:
                                console.log("Setting | Enable Dark translucent mode")
                                mainView.switchTheme(mainView.theme.DarkTranslucent, !designSettings.keepLockscreenWallpaper)
                                break
                            case mainView.theme.LightTranslucent:
                                console.log("Setting | Enable Light translucent mode")
                                mainView.switchTheme(mainView.theme.LightTranslucent, !designSettings.keepLockscreenWallpaper)
                                break
                            default:
                                console.log("Settings | Unknown theme selected: " + themeSettings.theme)
                        }

                        selectedMenuItem = themeSettingsItemTitle
                    }
                }

                Settings {
                    id: themeSettings
                    property int theme: mainView.theme.Dark
                }
            }

            MouseArea {
                id: securitySettingsItem
                width: parent.width
                implicitHeight: securitySettingsItemColumn.height
                preventStealing: true

                property var selectedMenuItem: securitySettingsItemTitle
                property bool menuState: false
                property double labelOpacity: 0.0

                Column {
                    id: securitySettingsItemColumn
                    width: parent.width

                    Button {
                        id: securitySettingsItemTitle

                        property var isActiveSecurityMode: false

                        enabled: false
                        padding: mainView.innerSpacing
                        width: parent.width
                        text: qsTr("Security mode is OFF")
                        contentItem: Row {
                            Text {
                                text: securitySettingsItemTitle.text
                                width: parent.width - securitySettingsItemTitleIcon.width - mainView.innerSpacing
                                font.family: regularFont.name
                                font.pointSize: mainView.largeFontSize
                                font.weight: securitySettingsItem.menuState ? Font.Black : Font.Normal
                                color: securitySettingsItem.menuState ? "white" : Universal.foreground
                            }
                            Image {
                                id: securitySettingsItemTitleIcon
                                source: Qt.resolvedUrl("icons/lock@2x.png")
                                visible: false

                                ColorOverlay {
                                    anchors.fill: securitySettingsItemTitleIcon
                                    source: securitySettingsItemTitleIcon
                                    color: mainView.fontColor
                                }
                            }
                        }
                        background: Rectangle {
                            anchors.fill: parent
                            color: securitySettingsItem.menuState === true ? mainView.accentColor : "transparent"
                        }

                        onTextChanged: {
                            securitySettingsItemTitleIcon.visible = text === securityModeOnOption.text
                        }
                    }
                    Button {
                        id: securityModeOffOption

                        property var isActiveSecurityMode: false

                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing
                        width: parent.width
                        visible: securitySettingsItem.menuState
                        text: qsTr("Security mode is OFF")
                        contentItem: Text {
                            text: securityModeOffOption.text
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: securitySettingsItem.selectedMenuItem === securityModeOffOption ? Font.Black : Font.Normal
                            color: "white"
                            opacity: securitySettingsItem.labelOpacity
                        }
                        background: Rectangle {
                            anchors.fill: parent
                            color: securitySettingsItem.menuState ? mainView.accentColor : "transparent"
                        }
                    }
                    Button {
                        id: securityModeOnOption

                        property var isActiveSecurityMode: true

                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing
                        width: parent.width
                        visible: securitySettingsItem.menuState
                        text: qsTr("Security mode is ON")
                        contentItem: Row {
                            Text {
                                text: securityModeOnOption.text
                                width: parent.width - securityModeOnOptionIcon.width - mainView.innerSpacing
                                font.family: regularFont.name
                                font.pointSize: mainView.mediumFontSize
                                font.weight: securitySettingsItem.selectedMenuItem === securityModeOnOption ? Font.Black : Font.Normal
                                color: "white"
                                opacity: securitySettingsItem.labelOpacity
                            }
                            Image {
                                id: securityModeOnOptionIcon
                                source: Qt.resolvedUrl("icons/lock@2x.png")
                            }
                        }
                        background: Rectangle {
                            anchors.fill: parent
                            color: securitySettingsItem.menuState ? mainView.accentColor : "transparent"
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.
                        onRunningChanged: {
                            if (!running && securitySettingsItem.menuState) {
                                console.log("Settings | Switch on security options labels")
                                securitySettingsItem.labelOpacity = 1.0
                            } else if (running && !securitySettingsItem.menuState) {
                                console.log("Settings | Switch off security option labels")
                                securitySettingsItem.labelOpacity = 0.0
                            }
                        }
                    }
                }

                Behavior on labelOpacity {
                    NumberAnimation {
                        duration: 250
                    }
                }

                onEntered: {
                    console.log("Settings | mouse entered")
                    preventStealing = !preventStealing
                    menuState = true
                }
                onCanceled: {
                    console.log("Settings | mouse cancelled")
                    preventStealing = !preventStealing
                    menuState = false
                    executeSelection()
                }
                onExited: {
                    console.log("Settings | mouse exited")
                    preventStealing = !preventStealing
                    menuState = false
                    executeSelection()
                }
                onMouseYChanged: {
                    var firstPoint = mapFromItem(securityModeOffOption, 0, 0)
                    var secondPoint = mapFromItem(securityModeOnOption, 0, 0)
                    var selectedItem

                    if (mouseY > firstPoint.y && mouseY < firstPoint.y + securityModeOffOption.height) {
                        selectedItem = securityModeOffOption
                    } else if (mouseY > secondPoint.y && mouseY < secondPoint.y + securityModeOnOption.height) {
                        selectedItem = securityModeOnOption
                    } else {
                        selectedItem = securitySettingsItemTitle
                    }
                    if (selectedMenuItem !== selectedItem) {
                        selectedMenuItem = selectedItem
                        if (selectedMenuItem !== securitySettingsItemTitle && mainView.useVibration) {
                            AN.SystemDispatcher.dispatch("volla.launcher.vibrationAction", {"duration": mainView.vibrationDuration})
                        }
                    }
                }

                function executeSelection() {
                    console.log("Settings | Execute mode selection: " + selectedMenuItem.text)
                    if (securitySettingsItemTitle.text !== selectedMenuItem.text) {
                        if (selectedMenuItem.text === securityModeOnOption.text) {
                            // Check, if password is set
                            AN.SystemDispatcher.dispatch("volla.launcher.checkSecurityPasswordAction", {})
                        } else if (selectedMenuItem.text === securityModeOffOption.text) {
                            passwordDialog.backgroundColor = mainView.fontColor.toString() === "white" || mainView.fontColor.toString() === "#ffffff"
                                    ? "#292929" : "#CCCCCC"
                            passwordDialog.definePasswordMode = false
                            passwordDialog.isPasswordSet = true
                            passwordDialog.open()
                        }
                    }
                }

                Dialog {
                    id: passwordDialog

                    anchors.centerIn: parent
                    width: parent.width - mainView.innerSpacing * 4
                    modal: true
                    dim: false

                    property var backgroundColor: "#292929"
                    property bool definePasswordMode: false
                    property bool isPasswordSet: false

                    onClosed: AN.SystemDispatcher.dispatch(
                                  "volla.launcher.androidWidget.modalVisibility",
                                  {"id": "settings-password", "visible": false})

                    onAboutToShow: AN.SystemDispatcher.dispatch(
                                       "volla.launcher.androidWidget.modalVisibility",
                                       {"id": "settings-password", "visible": true})

                    onOpened: {
                        passwordField.text = ""
                        confirmationField.text = ""
                        height: dialogTitle.height + passwordField.height +
                                dialogLabel.height + confirmationField.height +
                                keepPasswordCheckBox.height + okButton.height +
                                mainView.innerSpacing * 2
                    }

                    background: Rectangle {
                        anchors.fill: parent
                        color: passwordDialog.backgroundColor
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
                        id: dialogColumn

                        Label {
                            id: dialogTitle
                            text: qsTr("Enter password")
                            color: mainView.fontColor
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            bottomPadding: mainView.innerSpacing
                            background: Rectangle {
                                color: "transparent"
                                border.color: "transparent"
                            }
                        }

                        TextField {
                            id: passwordField
                            enabled: !keepPasswordCheckBox.checked || !keepPasswordCheckBox.visible
                            echoMode: TextField.Password
                            width: parent.width
                            color: mainView.fontColor
                            placeholderTextColor: "darkgrey"
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            background: Rectangle {
                                color: mainView.fontColor.toString() === "white" || mainView.fontColor.toString() === "#ffffff"
                                       ? "black" : "white"
                                border.color: "transparent"
                            }
                        }

                        Label {
                            id: dialogLabel
                            text: qsTr("Repeat password")
                            color: mainView.fontColor
                            topPadding: mainView.innerSpacing
                            bottomPadding: mainView.innerSpacing
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            visible: passwordDialog.definePasswordMode
                            background: Rectangle {
                                color: "transparent"
                                border.color: "transparent"
                            }
                        }

                        TextField {
                            id: confirmationField
                            enabled: !keepPasswordCheckBox.checked
                            echoMode: TextField.Password
                            width: parent.width
                            color: mainView.fontColor
                            placeholderTextColor: "darkgrey"
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            visible: passwordDialog.definePasswordMode
                            background: Rectangle {
                                color: mainView.fontColor.toString() === "white" || mainView.fontColor.toString() === "#ffffff"
                                       ? "black" : "white"
                                border.color: "transparent"
                            }
                        }

                        CheckBox {
                            id: keepPasswordCheckBox
                            width: parent.width
                            topPadding: mainView.innerSpacing
                            text: qsTr("Keep existing Password")
                            checked: passwordDialog.isPasswordSet
                            visible: passwordDialog.definePasswordMode
                            contentItem: Text {
                                text: keepPasswordCheckBox.text
                                wrapMode: Text.WordWrap
                                width: parent.width - leftPadding
                                leftPadding: 2 * mainView.innerSpacing
                                color: mainView.fontColor
                                font.family: regularFont.name
                                font.pointSize: mainView.mediumFontSize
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
                                    font.family: regularFont.name
                                    font.pointSize: mainView.mediumFontSize
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                background: Rectangle {
                                    color: "transparent"
                                    border.color: "gray"
                                }

                                onClicked: {
                                    securitySettingsItem.selectedMenuItem = securitySettingsItemTitle
                                    passwordDialog.close()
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
                                    font.family: regularFont.name
                                    font.pointSize: mainView.mediumFontSize
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                background: Rectangle {
                                    color: "transparent"
                                    border.color: "gray"
                                }

                                onClicked: {
                                    if (passwordDialog.definePasswordMode && !keepPasswordCheckBox.checked
                                            && passwordField.text !== confirmationField.text) {
                                        mainView.showToast(qsTr("Wrong password confirmation"))
                                    } else if (passwordDialog.definePasswordMode && !keepPasswordCheckBox.checked
                                               && passwordField.text.length < 4) {
                                        mainView.showToast(qsTr("Password needs at least four characters or numbers"))
                                    } else {
                                        AN.SystemDispatcher.dispatch(
                                                    "volla.launcher.securityModeAction",
                                                    {"password": passwordField.text,
                                                     "keepPassword": keepPasswordCheckBox.checked,
                                                     "activate": securitySettingsItem.selectedMenuItem === securityModeOnOption})
                                        passwordDialog.close()
                                    }
                                }
                            }
                        }
                    }
                }

                Connections {
                    target: AN.SystemDispatcher

                    onDispatched: {
                        if (type === "volla.launcher.securityModeResponse") {
                            if (message["succeeded"]) {
                                securitySettingsItemTitle.text = securitySettingsItem.selectedMenuItem.text
                                securitySettingsItemTitle.isActiveSecurityMode = securitySettingsItem.selectedMenuItem.isActiveSecurityMode
                                securitySettingsItem.selectedMenuItem = securitySettingsItemTitle
                                AN.SystemDispatcher.dispatch("volla.launcher.appCountAction", {})
                            } else {
                                securitySettingsItem.selectedMenuItem = securitySettingsItemTitle
                                mainView.showToast(qsTr("Wrong password"))
                            }
                        } else if (type === "volla.launcher.securityStateResponse") {
                            console.log("Settings | Security state: " + message["isActive"] + ", " + message["error"])
                            securitySettingsItemTitle.text = message["isActive"]  ? securityModeOnOption.text
                                                                                  : securityModeOffOption.text
                            securitySettingsItem.visible = message["error"] === undefined && message["isInstalled"] && message["isAvailable"]
                        } else if (type === "volla.launcher.checkSecurityPasswordResponse") {
                            console.log("Settings | Password is set: " + message["isPasswordSet"])
                            passwordDialog.backgroundColor = mainView.fontColor.toString() === "white" || mainView.fontColor.toString() === "#ffffff"
                                    ? "#292929" : "#CCCCCC"
                            passwordDialog.definePasswordMode = true
                            passwordDialog.isPasswordSet = message["isPasswordSet"]
                            passwordDialog.open()
                        }
                    }
                }
            }

            Item {
                id: newsSettingsItem
                width: parent.width
                implicitHeight: newsSettingsItemColumn.height

                Column {
                    id: newsSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var newsCheckboxes: new Array

                    HighlightButton {
                        id: newsSettingsItemTitle
                        width: parent.width
                        padding: mainView.innerSpacing
                        text: qsTr("News Channels")
                        boldText: newsSettingsItemColumn.menuState
                        onClicked: {
                            newsSettingsItemColumn.menuState = !newsSettingsItemColumn.menuState
                            if (newsSettingsItemColumn.menuState) {
                                console.log("Settings | Will create new checkboxes")
                                newsSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(newsSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy new checkboxes")
                                newsSettingsItemColumn.destroyCheckboxes()
                            }
                        }

                        Button {
                            id: mewsDescriptionButton
                            anchors.right: parent.right
                            topPadding: mainView.innerSpacing / 2
                            rightPadding: mainView.innerSpacing
                            leftPadding: mainView.innerSpacing
                            flat: true
                            text: "<font color='#808080'>ⓘ</font>"
                            font.pointSize: mainView.mediumFontSize
                            onClicked: {
                                console.log("Settings | Show news description")
                                infoDialog.backgroundColor = mainView.fontColor.toString() === "#ffffff" || mainView.fontColor.toString() === "white" ? "#292929" : "#CCCCCC"
                                infoDialog.dialogDescritpion = qsTr("To add a news source, enter the URL of an RSS or Atom feed into the text field on the springboard or share the URL from your browser with the Volla app.")
                                infoDialog.open()
                            }
                            visible: newsSettingsItemColumn.menuState
                        }
                    }

                    function createCheckboxes() {
                        var cannels = mainView.getFeeds()

                        for (var i = 0; i < cannels.length; i++) {
                            var component = Qt.createComponent("/Checkbox.qml", newsSettingsItemColumn)
                            var properties = { "actionId": cannels[i]["id"],
                                "text": cannels[i]["name"], "activeCheckbox": false, "checked": cannels[i]["activated"],
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                "hasRemoveButton": true, "accentColor": mainView.accentColor }
                            var object = component.createObject(newsSettingsItemColumn, properties)
                            object.activeCheckbox = true
                            newsSettingsItemColumn.newsCheckboxes.push(object)
                        }
                        console.log("Settings News checkboxes created")
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < newsSettingsItemColumn.newsCheckboxes.length; i++) {
                            var checkbox = newsSettingsItemColumn.newsCheckboxes[i]
                            checkbox.destroy()
                        }
                        newsSettingsItemColumn.newsCheckboxes = new Array
                    }

                    function updateSettings(channelId, active) {
                        console.log("Settings | Update settings for " + channelId + ", " + active)
                        mainView.updateFeed(channelId, active, mainView.settingsAction.UPDATE)
                    }

                    function removeSettings(channelId) {
                        console.log("Settings | Remove settings for " + channelId)
                        mainView.updateFeed(channelId, false, mainView.settingsAction.REMOVE)
                        for (var i = 0; i < newsSettingsItemColumn.newsCheckboxes.length; i++) {
                            var checkbox = newsSettingsItemColumn.newsCheckboxes[i]
                            if (checkbox.actionId === channelId) {
                                newsCheckboxes.splice(i, 1)
                                checkbox.destroy()
                            }
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }
            }

            Item {
                id: shortcutSettingsItem
                width: parent.width
                implicitHeight: shortcutSettingsItemColumn.height

                Column {
                    id: shortcutSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var checkboxes: new Array

                    HighlightButton {
                        id: shortcutSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        text: qsTr("Shortcuts")
                        boldText: shortcutSettingsItemColumn.menuState
                        onClicked: {
                            shortcutSettingsItemColumn.menuState = !shortcutSettingsItemColumn.menuState
                            if (shortcutSettingsItemColumn.menuState) {
                                console.log("Settings | Will create checkboxes")
                                shortcutSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(shortcutSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy checkboxes")
                                shortcutSettingsItemColumn.destroyCheckboxes()
                            }
                        }
                    }

                    function createCheckboxes() {
                        var shortcuts = mainView.getActions()

                        for (var i = 0; i < shortcuts.length; i++) {
                            var component = Qt.createComponent("/Checkbox.qml", shortcutSettingsItemColumn)
                            var properties = { "actionId": shortcuts[i]["id"],
                                "text": shortcuts[i]["name"], "checked": shortcuts[i]["activated"],
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                "hasRemoveButton": getFilteredShortcuts(mainView.defaultActions, "id", shortcuts[i]["id"]).length === 0,
                                "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                            var object = component.createObject(shortcutSettingsItemColumn, properties)
                            object.activeCheckbox = true
                            shortcutSettingsItemColumn.checkboxes.push(object)
                        }
                        addButton.visible = true
                        console.log("Settings | Checkboxes created")
                    }

                    function addCheckbox(actionId, label) {
                        var component = Qt.createComponent("/Checkbox.qml", shortcutSettingsItemColumn)
                        var properties = { "actionId": actionId, "text": label, "checked": true,
                            "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                            "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                            "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                            "hasRemoveButton": true, "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                        var object = component.createObject(shortcutSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        shortcutSettingsItemColumn.checkboxes.push(object)
                    }

                    function getFilteredShortcuts(array, key, value) {
                        return array.filter(function(e) {
                            return e[key] === value;
                        });
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < shortcutSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = shortcutSettingsItemColumn.checkboxes[i]
                            checkbox.destroy()
                        }
                        addButton.visible = false
                        shortcutSettingsItemColumn.checkboxes = new Array
                    }

                    function updateSettings(actionId, active) {
                        console.log("Settings | Update settings for " + actionId + ", " + active)
                        mainView.updateAction(actionId, active, mainView.settingsAction.UPDATE)
                    }

                    function removeSettings(actionId) {
                        console.log("Settings | Remove settings for " + actionId)
                        mainView.updateAction(actionId, false, mainView.settingsAction.REMOVE)
                        for (var i = 0; i < shortcutSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = shortcutSettingsItemColumn.checkboxes[i]
                            if (checkbox.actionId === actionId) {
                                checkboxes.splice(i, 1)
                                checkbox.destroy()
                            }
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }
            }

            Button {
                id: addButton
                leftPadding: mainView.innerSpacing + 6.0
                rightPadding: mainView.innerSpacing
                bottomPadding: mainView.innerSpacing / 2
                flat: true
                text: "+"
                font.family: regularFont.name
                font.pointSize: mainView.largeFontSize
                visible: false

                onClicked: {
                    appMenuModel.setData(mainView.getApps())
                    appMenu.popup(settingsPage)
                }

                Menu {
                    id: appMenu

                    property double fontSize: mainView.largeFontSoze / 72 * Screen.pixelDensity * 25.4

                    background: Rectangle {
                        implicitHeight:  contentItem.height
                        implicitWidth: 200
                        color: mainView.accentColor
                        radius: mainView.innerSpacing
                    }

                    contentItem: ListView {
                        id: appList
                        delegate: Button {
                            width: parent.width
                            leftPadding: mainView.innerSpacing
                            rightPadding: mainView.innerSpacing
                            topPadding: mainView.innerSpacing
                            bottomPadding: index === appMenuModel.count - 1 ? mainView.innerSpacing : 0
                            flat: true
                            contentItem: Text {
                                text: model.label
                                color: mainView.fontColor
                                font.family: regularFont.name
                                font.pointSize: mainView.mediumFontSize
                                elide: Text.ElideRight
                            }
                            background: Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                            }
                            onClicked: {
                                console.log("Settings | App " + model["label"] + " selected for shortcuts");
                                mainView.updateAction(
                                            model["package"], true, mainView.settingsAction.CREATE,
                                            {"id": model["package"], "name": qsTr("Open") + " " + model["label"], "activated": true} )
                                appMenuModel.append(
                                            {"id": model["package"], "name": qsTr("Open") + " " + model["label"], "activated": true} )

                                var component = Qt.createComponent("/Checkbox.qml", shortcutSettingsItemColumn)
                                var properties = { "actionId": model["package"],
                                    "text": qsTr("Open") + " " + model["label"], "checked": true,
                                    "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                    "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                    "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                    "hasRemoveButton": true, "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                                var object = component.createObject(shortcutSettingsItemColumn, properties)
                                shortcutSettingsItemColumn.checkboxes.push(object)
                                appMenu.close()
                            }
                        }
                        model: appMenuModel
                    }
                }

                ListModel {
                    id: appMenuModel
                    function setData(data) {
                        console.log("Settings | Menu size is " + data.length)
                        clear()
                        data.forEach(function(app, i) {
                            data[i].label = app.package in mainView.labelMap && app.shortcutId === undefined
                                    ? qsTr(mainView.labelMap[app.package]) : app.label
                            data[i].itemId = app.shortcutId !== undefined ? app.shortcutId : app.package
                        })
                        for (var i = 0; i < data.length; i++) {
                            append(data[i])
                        }
                    }

                }
            }

            Item {
                id: sourceSettingsItem
                width: parent.width
                implicitHeight: sourceSettingsItemColumn.height
                visible: true

                Column {
                    id: sourceSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var checkboxes: new Array

                    HighlightButton {
                        id: sourceSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        boldText: sourceSettingsItemColumn.menuState
                        text: qsTr("Source settings")
                        onClicked: {
                            sourceSettingsItemColumn.menuState = !sourceSettingsItemColumn.menuState
                            if (sourceSettingsItemColumn.menuState) {
                                console.log("Settings | Will create checkboxes")
                                sourceSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(sourceSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy checkboxes")
                                sourceSettingsItemColumn.destroyCheckboxes()
                            }
                        }
                    }

                    function createCheckboxes() {
                        var component = Qt.createComponent("/Checkbox.qml", sourceSettingsItemColumn)
                        var properties = { "actionId": "signal",
                                "text": qsTr("Signal"), "checked": sourceSettings.signalIsActivated,
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name}
                        var object = component.createObject(sourceSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        sourceSettingsItemColumn.checkboxes.push(object)
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < sourceSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = sourceSettingsItemColumn.checkboxes[i]
                            checkbox.destroy()
                        }
                        sourceSettingsItemColumn.checkboxes = new Array
                    }

                    function updateSettings(actionId, active) {
                        console.log("Settings | Update settings for " + actionId + ", " + active)

                        if (actionId === "signal") {
                            AN.SystemDispatcher.dispatch("volla.launcher.signalEnable", { "enableSignal": active})
                            mainView.updateSettings("activateSignal", active)
                            sourceSettings.signalIsActivated = active
                            mainView.isActiveSignal = active
                        }
                    }

                    Settings {
                        id: sourceSettings

                        property bool signalIsActivated: false
                    }

                    Connections {
                        target: AN.SystemDispatcher

                        onDispatched: {
                            if (type === "volla.launcher.signalAppNotInstalled") {
                                mainView.showToast(qsTr("Signal app is not installed"))
                                for (var i = 0; i < sourceSettingsItemColumn.checkboxes.length; i++) {
                                    var checkbox = sourceSettingsItemColumn.checkboxes[i]
                                    if (checkbox.actionId === "signal") checkbox.checked = false
                                }
                            }
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }          
            }

            Item {
                id: searchSettingsItem
                width: parent.width
                implicitHeight: searchSettingsItemColumn.height
                visible: true

                Column {
                    id: searchSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var checkboxes: new Array

                    HighlightButton {
                        id: searchSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        text: qsTr("Search engines")
                        boldText: searchSettingsItemColumn.menuState
                        onClicked: {
                            searchSettingsItemColumn.menuState = !searchSettingsItemColumn.menuState
                            if (searchSettingsItemColumn.menuState) {
                                console.log("Settings | Will create checkboxes")
                                searchSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(searchSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy checkboxes")
                                searchSettingsItemColumn.destroyCheckboxes()
                            }
                        }
                    }

                    function createCheckboxes() {
                        var component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        var properties = { "actionId": "duckduckgo",
                                "text": qsTr("DuckDuckGo"), "checked": mainView.getSearchMode() === mainView.searchMode.Duck,
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2, "isToggle": true,
                                "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                        var object = component.createObject(searchSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        searchSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", searchSettingsItemColumn)
                        properties["actionId"] = "startpage"
                        properties["text"] = qsTr("Startpage")
                        properties["checked"] = mainView.getSearchMode() === mainView.searchMode.StartPage
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(searchSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        searchSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "metager"
                        properties["text"] = qsTr("MetaGer")
                        properties["checked"] = mainView.getSearchMode() === mainView.searchMode.MetaGer
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(searchSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        searchSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", searchSettingsItemColumn)
                        properties["actionId"] = "brave"
                        properties["text"] = qsTr("Brave")
                        properties["checked"] = mainView.getSearchMode() === mainView.searchMode.Brave
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(searchSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        searchSettingsItemColumn.checkboxes.push(object)

                        if (mainView.searchEngineName !== undefined && mainView.searchEngineName.length > 0) {
                            component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                            properties["actionId"] = "custom"
                            properties["text"] = mainView.searchEngineName
                            properties["checked"] = mainView.getSearchMode() === mainView.searchMode.Custom
                            properties["accentColor"] = mainView.accentColor
                            properties["fontFamilyName"] = regularFont.name
                            object = component.createObject(searchSettingsItemColumn, properties)
                            object.activeCheckbox = true
                            searchSettingsItemColumn.checkboxes.push(object)
                        }

                        console.log("Settings | Checkboxes created")
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < searchSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = searchSettingsItemColumn.checkboxes[i]
                            checkbox.destroy()
                        }
                        searchSettingsItemColumn.checkboxes = new Array
                    }

                    function updateSettings(actionId, active) {
                        console.log("Settings | Update settings for " + actionId + ", " + active)

                        for (var i = 0; i < searchSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = searchSettingsItemColumn.checkboxes[i]
                            checkbox.activeCheckbox = false
                            checkbox.checked = checkbox.actionId === actionId && active ? active : !active
                            checkbox.activeCheckbox = true
                        }

                        if (actionId === "duckduckgo" && active) {
                            mainView.updateSearchMode(mainView.searchMode.Duck)
                        } else if (actionId === "startpage" && active) {
                            mainView.updateSearchMode(mainView.searchMode.StartPage)
                        } else if (actionId === "metager" && active) {
                            mainView.updateSearchMode(mainView.searchMode.MetaGer)
                        } else if (actionId === "brave" && active) {
                            mainView.updateSearchMode(mainView.searchMode.Brave)
                        } else if (actionId === "custom" && active) {
                            mainView.updateSearchMode(mainView.searchMode.Custom)
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }
            }

            Item {
                id: designSettingsItem
                width: parent.width
                implicitHeight: designSettingsItemColumn.height

                Column {
                    id: designSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var checkboxes: new Array

                    HighlightButton {
                        id: designSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        text: qsTr("Display and menus")
                        boldText: designSettingsItemColumn.menuState
                        onClicked: {
                            designSettingsItemColumn.menuState = !designSettingsItemColumn.menuState
                            if (designSettingsItemColumn.menuState) {
                                console.log("Settings | Will create checkboxes")
                                designSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(designSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy checkboxes")
                                designSettingsItemColumn.destroyCheckboxes()
                            }
                        }
                    }

                    function createCheckboxes() {
                        var component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        var properties = { "actionId": "fullscreen",
                                "text": qsTr("Fullscreen"), "checked": designSettings.fullscreen,
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                        var object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "coloredIcons"
                        properties["text"] = qsTr("Use colored app icons")
                        properties["checked"] = designSettings.useColoredIcons
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "showAppNames"
                        properties["text"] = qsTr("Show app names")
                        properties["checked"] = designSettings.showAppNames
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "startupIndex"
                        properties["text"] = qsTr("Show apps at startup")
                        properties["checked"] = designSettings.showAppsAtStartup
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name

                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "hapticMenus"
                        properties["text"] = qsTr("Use haptic menus")
                        properties["checked"] = designSettings.useHapticMenus
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "useGroupedApps"
                        properties["text"] = qsTr("Show frequently used apps")
                        properties["checked"] = designSettings.useGroupedApps
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "useCategories"
                        properties["text"] = qsTr("Use app categories")
                        properties["checked"] = designSettings.useCategories
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "leftHandedMenu"
                        properties["text"] = qsTr("Left-handed quick menu")
                        properties["checked"] = designSettings.leftHandedMenu
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "oneHandedOperation"
                        properties["text"] = qsTr("Swipe down for text input")
                        properties["checked"] = designSettings.leftHandedMenu
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        component = Qt.createComponent("/Checkbox.qml", designSettingsItemColumn)
                        properties["actionId"] = "keepLockscreenWallpaper"
                        properties["text"] = qsTr("Keep the wallpaper unchanged")
                        properties["checked"] = designSettings.leftHandedMenu
                        properties["accentColor"] = mainView.accentColor
                        properties["fontFamilyName"] = regularFont.name
                        object = component.createObject(designSettingsItemColumn, properties)
                        object.activeCheckbox = true
                        designSettingsItemColumn.checkboxes.push(object)

                        console.log("Settings | Checkboxes created")
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < designSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = designSettingsItemColumn.checkboxes[i]
                            checkbox.destroy()
                        }
                        designSettingsItemColumn.checkboxes = new Array
                    }

                    function updateSettings(actionId, active) {
                        console.log("Settings | Update settings for " + actionId + ", " + active)

                        if (actionId === "fullscreen") {
                            designSettings.fullscreen = active
                            designSettings.sync()
                            mainView.updateSettings("fullscreen", active)
                        } else if (actionId === "coloredIcons") {
                            designSettings.useColoredIcons = active
                            designSettings.sync()
                            mainView.updateGridView("coloredIcons", active)
                            mainView.useColoredIcons = active
                        } else if (actionId === "showAppNames") {
                            designSettings.showAppNames = active
                            designSettings.sync()
                            mainView.updateGridView("showAppNames", active)
                        } else if (actionId === "startupIndex") {
                            designSettings.showAppsAtStartup = active
                            designSettings.sync()
                            mainView.updateSettings("showAppsAtStartup", active)
                        } else if (actionId === "hapticMenus") {
                            designSettings.useHapticMenus = active
                            designSettings.sync()
                            mainView.updateSettings("useHapticMenus", active)
                        } else if (actionId === "useGroupedApps") {
                            designSettings.useGroupedApps = active
                            designSettings.sync()
                            mainView.updateGridView("useGroupedApps", active)
                        } else if (actionId === "useCategories") {
                            designSettings.useCategories = active
                            designSettings.sync()
                            mainView.updateGridView("useCategories", active)
                        } else if (actionId === "leftHandedMenu") {
                            designSettings.leftHandedMenu = active
                            designSettings.sync()
                            mainView.updateSettings("leftHandedMenu", active)
                        } else if (actionId === "oneHandedOperation") {
                            designSettings.oneHandedOperation = active
                            designSettings.sync()
                            mainView.updateSettings("oneHandedOperation", active)
                        } else if (actionId === "keepLockscreenWallpaper") {
                            designSettings.keepLockscreenWallpaper = active
                            designSettings.sync()
                            mainView.updateSettings("keepLockscreenWallpaper", active)
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0

                        onRunningChanged: {
                            console.log("Settings | Running changed to " + running)
                            if (!running) {
                                blurLabel.visible = designSettingsItemColumn.menuState
                                blurSlider.visible = designSettingsItemColumn.menuState
                                colorButton.visible = designSettingsItemColumn.menuState
                            }
                        }
                    }
                }

                Settings {
                    id: designSettings
                    property bool fullscreen: false
                    property bool useColoredIcons: false
                    property bool useGroupedApps: true
                    property bool useCategories: false
                    property bool showAppsAtStartup: false
                    property bool useHapticMenus: true
                    property bool showAppNames: true
                    property bool leftHandedMenu: false
                    property bool oneHandedOperation: true
                    property bool keepLockscreenWallpaper: false
                    property double blurEffect: 30
                }
            }

            Label {
                id: blurLabel
                topPadding: mainView.innerSpacing
                leftPadding: mainView.innerSpacing
                rightPadding: mainView.innerSpacing
                text: qsTr("Background blur")
                font.family: regularFont.name
                font.pointSize: mainView.mediumFontSize
                visible: false
            }

            Slider {
                id: blurSlider
                topPadding: mainView.innerSpacing
                leftPadding: mainView.innerSpacing
                rightPadding: mainView.innerSpacing
                width: parent.width
                from: 0
                to: 100
                value: designSettings.blurEffect
                visible: false

                background: Rectangle {
                    x: blurSlider.leftPadding
                    y: blurSlider.topPadding + blurSlider.availableHeight / 2 - height / 2
                    implicitWidth: 200
                    implicitHeight: 4
                    width: blurSlider.availableWidth
                    height: implicitHeight
                    radius: 2
                    color: "lightgray"

                    Rectangle {
                        width: blurSlider.visualPosition * parent.width
                        height: parent.height
                        color: mainView.accentColor
                        radius: 2
                    }
                }

                handle: Rectangle {
                    x: blurSlider.leftPadding + blurSlider.visualPosition * (blurSlider.availableWidth - width)
                    y: blurSlider.topPadding + blurSlider.availableHeight / 2 - height / 2
                    implicitWidth: mainView.largeFontSize
                    implicitHeight: mainView.largeFontSize
                    radius: mainView.largeFontSize / 2
                    color: mainView.accentColor
                    border.color: mainView.accentColor
                }

                onValueChanged: {
                    console.log("Settings | Blurr filter chanded to " + value)
                    designSettings.blurEffect = value
                    mainView.updateSettings("blurEffect", value)
                }
            }

            Button {
                id: colorButton
                width: parent.width
                height: mainView.largeFontSize + mainView.innerSpacing * 2
                text: qsTr("Accent Color")
                font.family: regularFont.name
                font.pointSize: mainView.mediumFontSize
                padding: mainView.innerSpacing
                flat: true
                visible: false
                contentItem: Text {
                    color: Universal.foreground
                    text: parent.text
                    font: parent.font
                    horizontalAlignment : Text.AlignLeft
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: mainView.innerSpacing
                    anchors.verticalCenter: parent.verticalCenter
                    width: height
                    height: parent.height * 0.6
                    color: mainView.accentColor
                    radius: 4
                    border.width: 1
                    border.color: Universal.foreground
                }

                onClicked: {
                    colorDialog.open()
                }
            }

            Item {
                id: widgetsSettingsItem
                width: parent.width
                implicitHeight: widgetsSettingsItemColumn.height

                property var defaultWidgets : [{ "id": 0, "name": qsTr("Weather"), "active": widgetsSettings.weatherWgtIsVisible },
                                               { "id": 1, "name": qsTr("Clock"), "active": widgetsSettings.clockWgtIsVisible },
                                               { "id": 2, "name": qsTr("Note"), "active": widgetsSettings.noteWgtIsVisible },
                                               { "id": 3, "name": qsTr("Dialer"), "active": widgetsSettings.dialerWgtIsVisible }]


                Column {
                    id: widgetsSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var checkboxes: new Array
                    property int builtInCheckboxCount: widgetsSettingsItem.defaultWidgets.length
                    property var androidWidgets: []

                    HighlightButton {
                        id: widgetsSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        text: qsTr("Widgets")
                        boldText: widgetsSettingsItemColumn.menuState
                        onClicked: {
                            widgetsSettingsItemColumn.menuState = !widgetsSettingsItemColumn.menuState
                            if (widgetsSettingsItemColumn.menuState) {
                                console.log("Settings | Will create checkboxes")
                                widgetsSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(widgetsSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy checkboxes")
                                widgetsSettingsItemColumn.destroyCheckboxes()
                            }
                        }

                        Button {
                            id: widgetsDescriptionButton
                            anchors.right: parent.right
                            topPadding: mainView.innerSpacing / 2
                            rightPadding: mainView.innerSpacing
                            leftPadding: mainView.innerSpacing
                            flat: true
                            text: "<font color='#808080'>ⓘ</font>"
                            font.pointSize: mainView.mediumFontSize
                            visible: widgetsSettingsItemColumn.menuState
                            Accessible.name: qsTr("Widget arrangement instructions")
                            onClicked: {
                                infoDialog.backgroundColor =
                                        mainView.fontColor.toString() === "#ffffff" ||
                                        mainView.fontColor.toString() === "white"
                                        ? "#292929" : "#CCCCCC"
                                infoDialog.dialogDescritpion = qsTr("Hold a widget to place it. Drag a widget to move it, or drag its lower corner to resize it. Tap empty space to finish arranging.")
                                infoDialog.open()
                            }
                        }
                    }

                    HighlightButton {
                        id: androidWidgetButton
                        flat: true
                        highlighted: true
                        visible: widgetsSettingsItemColumn.menuState &&
                                 Qt.platform.os === "android"
                        x: mainView.innerSpacing
                        topPadding: mainView.innerSpacing / 2
                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing / 2
                        contentItem: Text {
                            width: parent.width - 2 * mainView.innerSpacing
                            text: qsTr("Add Android widget")
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            id: androidWidgetButtonBackground
                            anchors.fill: parent
                            color: "transparent"
                            border.color: Universal.foreground
                            border.width: 1
                        }
                        onPressed: androidWidgetButtonBackground.color = mainView.accentColor
                        onReleased: androidWidgetButtonBackground.color = "transparent"
                        onCanceled: androidWidgetButtonBackground.color = "transparent"
                        onClicked: {
                            androidWidgetButtonBackground.color = "transparent"
                            AN.SystemDispatcher.dispatch(
                                        "volla.launcher.androidWidget.add", {})
                        }
                    }

                    function createCheckboxes() {
                        for (var i = 0; i < widgetsSettingsItem.defaultWidgets.length; i++) {
                            var component = Qt.createComponent("/Checkbox.qml", widgetsSettingsItemColumn)
                            var properties = { "actionId": widgetsSettingsItem.defaultWidgets[i].id,
                                "text": widgetsSettingsItem.defaultWidgets[i].name,
                                "checked": widgetsSettingsItem.defaultWidgets[i].active,
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                "hasRemoveButton": false, // Relevant as soon more widgets can be installed
                                "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                            var object = component.createObject(widgetsSettingsItemColumn, properties)
                            object.activeCheckbox = true
                            widgetsSettingsItemColumn.checkboxes.push(object)
                        }
                        AN.SystemDispatcher.dispatch("volla.launcher.androidWidget.list", {})
                        console.log("Settings | Checkboxes created")
                    }

                    function updateAndroidWidgetCheckboxes(widgets) {
                        widgetsSettingsItemColumn.androidWidgets = widgets
                        while (widgetsSettingsItemColumn.checkboxes.length >
                               widgetsSettingsItemColumn.builtInCheckboxCount) {
                            var oldCheckbox = widgetsSettingsItemColumn.checkboxes.pop()
                            oldCheckbox.destroy()
                        }
                        if (!widgetsSettingsItemColumn.menuState) return
                        for (var i = 0; i < widgets.length; i++) {
                            var component = Qt.createComponent("/Checkbox.qml",
                                                               widgetsSettingsItemColumn)
                            var properties = {
                                "actionId": "android-widget:" + widgets[i].id,
                                "text": widgets[i].label,
                                "checked": widgets[i].visible !== false,
                                "labelFontSize": mainView.mediumFontSize,
                                "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing,
                                "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2,
                                "topPadding": mainView.innerSpacing / 2,
                                "hasRemoveButton": true,
                                "accentColor": mainView.accentColor,
                                "fontFamilyName": regularFont.name
                            }
                            var object = component.createObject(
                                        widgetsSettingsItemColumn, properties)
                            object.activeCheckbox = true
                            widgetsSettingsItemColumn.checkboxes.push(object)
                        }
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < widgetsSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = widgetsSettingsItemColumn.checkboxes[i]
                            checkbox.destroy()
                        }
                        widgetsSettingsItemColumn.checkboxes = new Array
                    }

                    function removeSettings(actionId) {
                        var widgetId = parseInt(String(actionId).substring(
                                                    "android-widget:".length))
                        if (isNaN(widgetId)) return
                        AN.SystemDispatcher.dispatch(
                                    "volla.launcher.androidWidget.remove",
                                    {"id": widgetId})
                    }

                    function updateSettings(actionId, active) {
                        console.log("Settings | Update settings for " + actionId + ", " + active)
                        var action = String(actionId)
                        if (action.indexOf("android-widget:") === 0) {
                            var widgetId = parseInt(action.substring(
                                                       "android-widget:".length), 10)
                            if (isNaN(widgetId)) return
                            AN.SystemDispatcher.dispatch(
                                        "volla.launcher.androidWidget.visibility",
                                        {"id": widgetId, "visible": active})
                            return
                        }

                        switch (actionId) {
                            case 0:
                                widgetsSettings.weatherWgtIsVisible = active
                                break
                            case 1:
                                widgetsSettings.clockWgtIsVisible = active
                                break
                            case 2:
                                widgetsSettings.noteWgtIsVisible = active
                                break
                            case 3:
                                widgetsSettings.dialerWgtIsVisible = active
                                break
                            default:
                                break
                        }

                        widgetsSettingsItem.defaultWidgets[actionId].active = active
                        widgetsSettings.sync()
                        mainView.updateWidgets(actionId, active)
                    }
                }

                Connections {
                    target: AN.SystemDispatcher
                    onDispatched: {
                        if (type === "volla.launcher.androidWidgetsChanged") {
                            widgetsSettingsItemColumn.updateAndroidWidgetCheckboxes(
                                        message.widgets || [])
                        } else if (type === "volla.launcher.androidWidgetError") {
                            var errorMessage = message.message || ""
                            switch (errorMessage) {
                            case "Unable to open Android widget picker":
                                errorMessage = qsTr("Unable to open Android widget picker")
                                break
                            case "The selected widget could not be added":
                                errorMessage = qsTr("The selected widget could not be added")
                                break
                            case "Unable to configure the selected widget":
                                errorMessage = qsTr("Unable to configure the selected widget")
                                break
                            case "Unable to save Android widget settings":
                                errorMessage = qsTr("Unable to save Android widget settings")
                                break
                            }
                            mainView.showToast(errorMessage)
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }

                Settings {
                    id: widgetsSettings
                    property bool clockWgtIsVisible: mainView.isTablet ? true : false
                    property bool weatherWgtIsVisible: mainView.isTablet ? true : false
                    property bool noteWgtIsVisible: mainView.isTablet ? true : false
                    property bool dialerWgtIsVisible: false
                }
            }

            Item {
                id: pluginSettingsItem
                width: parent.width
                implicitHeight: pluginSettingsItemColumn.height
                visible: true

                Column {
                    id: pluginSettingsItemColumn
                    width: parent.width

                    property bool menuState: false
                    property var checkboxes: new Array
                    property var availablePlugins: new Array
                    property var dpluginListUrl: "https://raw.githubusercontent.com/HelloVolla/android-launcher-plugins/dev/VollaPluginList.json"
                    property var pluginListUrl: "https://raw.githubusercontent.com/HelloVolla/android-launcher-plugins/master/VollaPluginList.json"

                    Button {
                        id: pluginSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        contentItem: Text {
                            width: parent.width - 2 * pluginSettingsItemButton.padding
                            text: qsTr("Springboard Skills")
                            font.family: regularFont.name
                            font.pointSize: mainView.largeFontSize
                            font.weight: pluginSettingsItemColumn.menuState ? Font.Black : Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                        }
                        onClicked: {
                            pluginSettingsItemColumn.menuState = !pluginSettingsItemColumn.menuState
                            if (pluginSettingsItemColumn.menuState) {
                                console.log("Settings | Will create checkboxes")
                                pluginSettingsItemColumn.createCheckboxes()
                                settingsColumn.closeAllItemsExcept(pluginSettingsItemColumn)
                            } else {
                                console.log("Settings | Will destroy checkboxes")
                                pluginSettingsItemColumn.destroyCheckboxes()
                            }
                        }
                     }

                    function loadAvailablePlugins() {
                        console.log("Settings | Load plugins from " + pluginListUrl)
                        availablePlugins = new Array
                        var xhr = new XMLHttpRequest();
                        var temp;
                        xhr.onreadystatechange = function() {
                            if (xhr.readyState === XMLHttpRequest.DONE) {
                                console.log("Settings | Got plugins request response")
                                if (xhr.status === 200) {
                                    console.log("Settings | plugin responste status 200")
                                    var jsonData = JSON.parse(xhr.responseText)
                                    console.log("Settings | jsonData " + jsonData["pluginList"])
                                    availablePlugins = jsonData["pluginList"]
                                    var installedPlugins = mainView.getInstalledPlugins()
                                    var installedPluginIds = new Array
                                    for (var i = 0; i < availablePlugins.length; i++) {
                                        availablePlugins[i].isEnabled = installedPlugins.some(plugin => plugin.id === availablePlugins[i].id)
                                        var installedPlugin = installedPlugins.find(plugin => plugin.id === availablePlugins[i].id)
                                        if (installedPlugin !== undefined && installedPlugin.version < availablePlugins[i].version) {
                                            mainView.updateInstalledPlugins(pluginMetadata, true, function(success) {
                                                if (!success) {
                                                    console.log("Settings | Successfully updated plugin " + availablePlugins[i].id)
                                                }
                                            })
                                        }
                                    }
                                } else {
                                    mainView.showToast(qsTr("Couldn't load available plugins"))
                                    console.error("Settings | Error retrieving available plugins:", xhr.status)
                                    availablePlugins = mainView.getInstalledPlugins()
                                    for (i = 0; i < availablePlugins.length; i++) {
                                        availablePlugins[i].isEnabled = true
                                    }
                                }
                            }
                        };
                        xhr.open("GET", pluginListUrl);
                        console.log("Settings | Sending available plugins request");
                        xhr.send();
                    }

                    function createCheckboxes() {
                        for (var i = 0; i < pluginSettingsItemColumn.availablePlugins.length; i++) {
                            var component = Qt.createComponent("/Checkbox.qml", pluginSettingsItemColumn)
                            var properties = { "actionId": availablePlugins[i]["id"],
                                "text": availablePlugins[i]["name"], "checked": availablePlugins[i]["isEnabled"],
                                "labelFontSize": mainView.mediumFontSize, "circleSize": mainView.largeFontSize,
                                "leftPadding": mainView.innerSpacing, "rightPadding": mainView.innerSpacing,
                                "bottomPadding": mainView.innerSpacing / 2, "topPadding": mainView.innerSpacing / 2,
                                "hasDescriptionButton": true, "accentColor": mainView.accentColor, "fontFamilyName" : regularFont.name }
                            var object = component.createObject(pluginSettingsItemColumn, properties)
                            object.activeCheckbox = true
                            pluginSettingsItemColumn.checkboxes.push(object)
                        }
                        console.log("Settings | Checkboxes created")
                    }

                    function destroyCheckboxes() {
                        for (var i = 0; i < pluginSettingsItemColumn.checkboxes.length; i++) {
                            var checkbox = pluginSettingsItemColumn.checkboxes[i]
                            checkbox.destroy()
                        }
                        pluginSettingsItemColumn.checkboxes = new Array
                    }

                    function showDescription(actionId) {
                        infoDialog.backgroundColor = mainView.fontColor.toString() === "#ffffff" || mainView.fontColor.toString() === "white" ? "#292929" : "#CCCCCC"
                        for (var i = 0; i < pluginSettingsItemColumn.availablePlugins.length; i++) {
                            if (pluginSettingsItemColumn.availablePlugins[i].id === actionId) {
                                infoDialog.dialogDescritpion = pluginSettingsItemColumn.availablePlugins[i].description
                            }
                        }
                        infoDialog.open()
                    }

                    function updateSettings(actionId, active) {
                        console.log("Settings | Update plugin settings for " + actionId + ", " + active)
                        var pluginMetadata = availablePlugins.find(p => p.id === actionId)
                        pluginMetadata.isEnabled = active
                        mainView.updateInstalledPlugins(pluginMetadata, active, function(success) {
                            if (!success) {
                                for (var i = 0; i < pluginSettingsItemColumn.checkboxes.length; i++) {
                                    var checkbox = pluginSettingsItemColumn.checkboxes[i]
                                    if (checkbox.actionId === actionId) checkbox.checked = false
                                }
                            }
                        })
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }
            }

            Item {
                id: resetSettingsItem
                width: parent.width
                implicitHeight: resetSettingsItemColumn.height

                Column {
                    id: resetSettingsItemColumn
                    width: parent.width
                    spacing: mainView.innerSpacing  / 2
                    bottomPadding: mainView.innerSpacing * 2

                    property bool menuState: false

                    onMenuStateChanged: {
                        if (resetSettingsItemColumn.menuState) {
                            resetNewsButton.visible = true
                            timer.setTimeout(function() {
                                reseetShortcutsButton.visible = true
                                timer.setTimeout(function() {
                                    resetContactsButton.visible = true
                                    timer.setTimeout(function() {
                                        resetLauncherButton.visible = true
                                        timer.setTimeout(function() {
                                            restartLauncherButton.visible = true
                                        }, 50)
                                    }, 50)
                                }, 50)
                            }, 50)
                        } else {
                            restartLauncherButton.visible = false
                            timer.setTimeout(function() {
                                resetLauncherButton.visible = false
                                timer.setTimeout(function() {
                                    resetContactsButton.visible = false
                                    timer.setTimeout(function() {
                                        reseetShortcutsButton.visible = false
                                        timer.setTimeout(function() {
                                            resetNewsButton.visible = false
                                        }, 50)
                                    }, 50)
                                }, 50)
                            }, 50)
                        }
                    }

                    Timer {
                        id: timer
                        function setTimeout(cb, delayTime) {
                            timer.interval = delayTime
                            timer.repeat = false
                            timer.triggered.connect(cb)
                            timer.triggered.connect(function release () {
                                timer.triggered.disconnect(cb) // This is important
                                timer.triggered.disconnect(release) // This is important as well
                            })
                            timer.start()
                        }
                    }

                    HighlightButton {
                        id: resetSettingsItemButton
                        width: parent.width
                        padding: mainView.innerSpacing
                        text: qsTr("Reset options")
                        boldText: resetSettingsItemColumn.menuState
                        onClicked: {
                            resetSettingsItemColumn.menuState = !resetSettingsItemColumn.menuState
                            settingsColumn.closeAllItemsExcept(resetSettingsItemColumn)
                        }
                    }

                    Button {
                        id: resetNewsButton
                        flat: true
                        highlighted: true
                        visible: false
                        x: mainView.innerSpacing
                        topPadding: mainView.innerSpacing / 2
                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding:mainView.innerSpacing / 2
                        contentItem: Text {
                            width: parent.width - 2 * resetSettingsItemButton.padding
                            text: qsTr("Reset news feeds")
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            id: resetNewsButtonBackground
                            anchors.fill: parent
                            color: "transparent"
                            border.color: Universal.foreground
                            border.width: 1
                        }
                        onPressed: {
                            resetNewsButtonBackground.color = mainView.accentColor
                        }
                        onClicked: {
                            resetNewsButtonBackground.color = "transparent"
                            resetSettingsItemColumn.menuState = false
                            mainView.resetFeeds()
                        }
                    }

                    Button {
                        id: reseetShortcutsButton
                        flat: true
                        highlighted: true
                        visible: false
                        x: mainView.innerSpacing
                        topPadding: mainView.innerSpacing / 2
                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing / 2
                        contentItem: Text {
                            width: parent.width - 2 * resetSettingsItemButton.padding
                            text: qsTr("Reset shorcuts")
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            id: reseetShortcutsButtonBackground
                            anchors.fill: parent
                            color: "transparent"
                            border.color: Universal.foreground
                            border.width: 1
                        }
                        onPressed: {
                            reseetShortcutsButtonBackground.color = mainView.accentColor
                        }
                        onClicked: {
                            reseetShortcutsButtonBackground.color = "transparent"
                            resetSettingsItemColumn.menuState = false
                            mainView.resetActions()
                        }
                    }

                    Button {
                        id: resetContactsButton
                        flat: true
                        highlighted: true
                        visible: false
                        x: mainView.innerSpacing
                        topPadding: mainView.innerSpacing / 2
                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing / 2
                        contentItem: Text {
                            width: parent.width - 2 * resetSettingsItemButton.padding
                            text: qsTr("Reload contacts")
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            id: resetContactsButtonBackground
                            anchors.fill: parent
                            color: "transparent"
                            border.color: Universal.foreground
                            border.width: 1
                        }
                        onPressed: {
                            resetContactsButtonBackground.color = mainView.accentColor
                        }
                        onClicked: {
                            resetContactsButtonBackground.color = "transparent"
                            resetSettingsItemColumn.menuState = false
                            mainView.resetContacts()
                        }
                    }

                    Button {
                        id: resetLauncherButton
                        flat: true
                        highlighted: true
                        visible: false
                        x: mainView.innerSpacing
                        topPadding: mainView.innerSpacing / 2
                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing / 2
                        contentItem: Text {
                            width: parent.width - 2 * resetSettingsItemButton.padding
                            text: qsTr("Reset launcher")
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            id: reseetLauncherButtonBackground
                            anchors.fill: parent
                            color: "transparent"
                            border.color: Universal.foreground
                            border.width: 1
                        }
                        onPressed: {
                            reseetLauncherButtonBackground.color = mainView.accentColor
                        }
                        onClicked: {
                            reseetLauncherButtonBackground.color = "transparent"
                            resetSettingsItemColumn.menuState = false
                            mainView.resetLauncher()
                        }
                    }

                    Button {
                        id: restartLauncherButton
                        flat: true
                        highlighted: true
                        visible: false
                        x: mainView.innerSpacing
                        topPadding: mainView.innerSpacing / 2
                        leftPadding: mainView.innerSpacing
                        rightPadding: mainView.innerSpacing
                        bottomPadding: mainView.innerSpacing / 2
                        contentItem: Text {
                            width: parent.width - 2 * resetSettingsItemButton.padding
                            text: qsTr("Restart app")
                            font.family: regularFont.name
                            font.pointSize: mainView.mediumFontSize
                            font.weight: Font.Normal
                            color: Universal.foreground
                        }
                        background: Rectangle {
                            id: restartLauncherButtonBackground
                            anchors.fill: parent
                            color: "transparent"
                            border.color: Universal.foreground
                            border.width: 1
                        }
                        onPressed: {
                            restartLauncherButtonBackground.color = mainView.accentColor
                        }
                        onClicked: {
                            restartLauncherButtonBackground.color = "transparent"
                            resetSettingsItemColumn.menuState = false
                            Qt.quit()
                        }
                    }
                }

                Behavior on implicitHeight {
                    NumberAnimation {
                        duration: 250.0
                    }
                }
            }
        }
    }

    Dialog {
        id: infoDialog

        anchors.centerIn: parent
        width: parent.width - mainView.innerSpacing * 4
        modal: true
        dim: false

        property var backgroundColor: "#292929"
        property var dialogDescritpion: ""

        onAboutToShow: AN.SystemDispatcher.dispatch(
                      "volla.launcher.androidWidget.modalVisibility",
                      {"id": "settings-info", "visible": true})
        onClosed: AN.SystemDispatcher.dispatch(
                      "volla.launcher.androidWidget.modalVisibility",
                      {"id": "settings-info", "visible": false})

        background: Rectangle {
            anchors.fill: parent
            color: infoDialog.backgroundColor
            border.color: "transparent"
            radius: mainView.innerSpacing / 2
        }

        contentItem: Column {
            spacing: mainView.innerSpacing / 2

            Label {
                id: infoDialogTitle
                width: parent.width
                padding: mainView.innerSpacing / 2
                text: infoDialog.dialogDescritpion
                color: mainView.fontColor
                wrapMode: Text.WordWrap
                font.family: regularFont.name
                font.pointSize: mainView.mediumFontSize
                background: Rectangle {
                    color: "transparent"
                    border.color: "transparent"
                }
            }

            Button {
                id: pluginOkButton
                anchors.right: parent.right
                width: parent.width / 2 - mainView.innerSpacing / 2
                padding: mainView.innerSpacing / 2
                flat: true
                text: qsTr("Ok")

                contentItem: Text {
                    text: okButton.text
                    color: mainView.fontColor
                    font.family: regularFont.name
                    font.pointSize: mainView.mediumFontSize
                    horizontalAlignment: Text.AlignHCenter
                }

                background: Rectangle {
                    color: "transparent"
                    border.color: "gray"
                }

                onClicked: {
                    infoDialog.close()
                }
            }
        }
    }
    
    Dialog {
        id: colorDialog
        title: qsTr("Choose Accent Color")
        width: mainView.isTablet ? 400 : Math.min(parent.width - 40, 350)
        height: 340
        x: (parent.width - width) / 2
        y: (parent.height - height) / 3
        modal: true
        onAboutToShow: AN.SystemDispatcher.dispatch(
                      "volla.launcher.androidWidget.modalVisibility",
                      {"id": "settings-color", "visible": true})
        onClosed: AN.SystemDispatcher.dispatch(
                      "volla.launcher.androidWidget.modalVisibility",
                      {"id": "settings-color", "visible": false})
        background: Rectangle {
            color: Universal.background
            radius: mainView.innerSpacing / 2
        }
        
        property var predefinedColors: [
            "#ff5722", "#e91e63", "#9c27b0", "#673ab7",
            "#3f51b5", "#2196f3", "#03a9f4", "#00bcd4",
            "#009688", "#4caf50", "#8bc34a", "#cddc39",
            "#ffeb3b", "#ffc107", "#ff9800", "#ff5722"
        ]
        
        contentItem: Column {
            spacing: 12
            
            Grid {
                id: colorGrid
                width: parent.width - 24
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 4
                rowSpacing: 4
                columnSpacing: 4
                
                Repeater {
                    model: colorDialog.predefinedColors
                    
                    Rectangle {
                        width: (colorGrid.width - 12) / 4
                        height: 50
                        color: modelData
                        radius: 4
                        border.width: mainView.accentColor === modelData ? 3 : 1
                        border.color: mainView.accentColor === modelData ? "white" : "#888888"
                        
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                mainView.updateSettings("customAccentColor", modelData)
                                colorDialog.close()
                            }
                        }

                    }
                }
            }
            
            Row {
                width: parent.width - 24
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                
                Button {
                    id: resetButton
                    width: (parent.width - parent.spacing) / 2
                    height: 40
                    text: qsTr("Reset to Default")
                    onClicked: {
                        mainView.updateSettings("customAccentColor", "")
                        colorDialog.close()
                    }
                }
                
                Button {
                    id: closeButton
                    width: (parent.width - parent.spacing) / 2
                    height: 40
                    text: qsTr("Close")
                    onClicked: {
                        colorDialog.close()
                    }
                }
            }
        }

    }

}
