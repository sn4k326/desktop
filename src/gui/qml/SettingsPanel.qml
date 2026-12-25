// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Kaloyan Chehlarski <k.chehlarski@opencloud.eu>

import QtQml.Models
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import eu.OpenCloud.gui 1.0

Pane {
    id: generalSettingsPanel
    readonly property GeneralSettings generalSettings: ocContext
    readonly property OCQuickWidget widget: ocQuickWidget

    anchors.fill: parent

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    Connections {
        target: widget

        function onFocusFirst() {
            if (startOnLoginCheckBox.enabled && startOnLoginCheckBox.visible) {
                startOnLoginCheckBox.forceActiveFocus(Qt.TabFocusReason);
            } else {
                languageComboBox.forceActiveFocus(Qt.TabFocusReason);
            }
        }

        function onFocusLast() {
            aboutButton.forceActiveFocus(Qt.TabFocusReason);
        }
    }

    // Reusable GroupBox with title inside the rectangle
    component OCGroupBox: GroupBox {
        id: groupBoxRoot
        default property alias content: layout.children // add children to the ColumnLayout

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        Layout.preferredWidth: 1

        label: Label {
            visible: false
        }

        ColumnLayout {
            id: layout
            anchors.fill: parent

            spacing: 0

            Label {
                text: groupBoxRoot.title
                horizontalAlignment: Text.AlignHCenter
                Layout.bottomMargin: 10
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        OCGroupBox {
            title: qsTranslate("OCC::GeneralSettings", "General Settings")

            CheckBox {
                id: startOnLoginCheckBox
                text: qsTranslate("OCC::GeneralSettings", "Start on Login")
                leftPadding: 0
                rightPadding: 0

                // Hide the option completely when installed from the Windows store
                visible: !(Qt.platform.os == "windows" && OCUtils.isInstalledByStore)

                checked: OCUtils.hasSystemLaunchOnStartup || OCUtils.hasLaunchOnStartup
                onToggled: {
                    if (visible && enabled)
                        OCUtils.hasLaunchOnStartup = checked;
                }

                // When the system launch on startup is enabled, grey out the checkbox and show an info tooltip
                enabled: !OCUtils.hasSystemLaunchOnStartup
                ToolTip.text: qsTranslate("OCC::GeneralSettings", "You cannot disable autostart because system-wide autostart is enabled.")
                ToolTip.visible: OCUtils.hasSystemLaunchOnStartup && hovered
            }

            RowLayout {
                Label {
                    text: qsTranslate("OCC::GeneralSettings", "Language")
                }

                ComboBox {
                    id: languageComboBox
                    Layout.fillWidth: true

                    Accessible.name: qsTranslate("OCC::GeneralSettings", "Language selector")

                    Dialog {
                        id: languageChangeRestartDialog
                        parent: generalSettingsPanel

                        anchors.centerIn: parent

                        contentItem: Label {
                            text: qsTranslate("OCC::GeneralSettings", "Language changes require a restart of this application to take effect.")
                        }

                        standardButtons: Dialog.Ok
                        modal: true
                        closePolicy: Popup.CloseOnEscape
                        popupType: Popup.Window
                        visible: false

                        // Hack: without this, on Plasma/X11 the window will shrink vertically (and the Ok button will disappear)
                        // while the window closing animation is playing
                        onAboutToHide: {
                            width = width;
                            height = height;
                        }
                        onClosed: {
                            width = undefined;
                            height = undefined;
                        }
                    }

                    textRole: "displayName"
                    valueRole: "languageId"
                    model: generalSettings.allLanguages
                    currentIndex: {
                        let id = generalSettings.language;
                        for (let i = 0; i < generalSettings.allLanguages.length; ++i) {
                            if (generalSettings.allLanguages[i].languageId == id) {
                                return i;
                            }
                        }
                        return 0;
                    }
                    onCurrentValueChanged: {
                        if (currentValue == generalSettings.language) // Triggered on instantiation
                            return;

                        generalSettings.language = currentValue;
                        languageChangeRestartDialog.visible = true;
                    }
                }
            }
        }

        OCGroupBox {
            title: qsTranslate("OCC::GeneralSettings", "Advanced")

            CheckBox {
                text: qsTranslate("OCC::GeneralSettings", "Sync hidden files")
                leftPadding: 0
                rightPadding: 0

                enabled: FolderMan.folders.length != 0
                checked: !FolderMan.ignoreHiddenFiles
                onToggled: FolderMan.ignoreHiddenFiles = !checked
            }

            CheckBox {
                text: qsTranslate("OCC::GeneralSettings", "Show crash reporter")
                leftPadding: 0
                rightPadding: 0

                checked: generalSettings.crashReporter
                onToggled: generalSettings.crashReporter = checked
                visible: generalSettings.themeHasCrashReporter
            }

            CheckBox {
                text: qsTranslate("OCC::GeneralSettings", "Move remotely deleted files to the local trash bin instead of deleting them")
                leftPadding: 0
                rightPadding: 0

                checked: generalSettings.moveToTrash
                onToggled: generalSettings.moveToTrash = checked
            }

            RowLayout {
                visible: generalSettings.supportsReleaseUnchanged

                CheckBox {
                    id: releaseUnchangedCheckBox
                    text: qsTranslate("OCC::GeneralSettings", "Free up space of files not changed for")
                    leftPadding: 0
                    rightPadding: 0

                    checked: generalSettings.releaseMaxDays > 0
                    onToggled: generalSettings.releaseMaxDays = checked ? 30 : 0
                }

                DaysComboBox {
                    Accessible.name: qsTranslate("OCC::GeneralSettings", "Days until unchanged files are freed up")
                    enabled: releaseUnchangedCheckBox.checked
                    days: generalSettings.releaseMaxDays
                    onDaysSelected: value => generalSettings.releaseMaxDays = value
                }
            }

            RowLayout {
                visible: generalSettings.supportsReleaseUnchanged
                enabled: releaseUnchangedCheckBox.checked

                CheckBox {
                    id: releaseLargeCheckBox
                    text: qsTranslate("OCC::GeneralSettings", "Free up files larger than")
                    leftPadding: 0
                    rightPadding: 0

                    checked: generalSettings.releaseLargeFileSizeGB > 0
                    onToggled: {
                        // set the size first, checked is bound to it
                        generalSettings.releaseLargeFileSizeGB = checked ? 1 : 0;
                        if (checked && generalSettings.releaseMaxDaysLarge == 0)
                            generalSettings.releaseMaxDaysLarge = 10;
                    }
                }

                SpinBox {
                    Accessible.name: qsTranslate("OCC::GeneralSettings", "Size of large files in GB")
                    enabled: releaseLargeCheckBox.checked
                    editable: true
                    from: 1
                    to: 1000
                    value: Math.max(1, generalSettings.releaseLargeFileSizeGB)
                    onValueModified: generalSettings.releaseLargeFileSizeGB = value
                }

                Label {
                    text: qsTranslate("OCC::GeneralSettings", "GB already after")
                }

                DaysComboBox {
                    Accessible.name: qsTranslate("OCC::GeneralSettings", "Days until large unchanged files are freed up")
                    enabled: releaseLargeCheckBox.checked
                    days: generalSettings.releaseMaxDaysLarge
                    onDaysSelected: value => generalSettings.releaseMaxDaysLarge = value
                }
            }

            RowLayout {
                Button {
                    text: qsTranslate("OCC::GeneralSettings", "Edit Ignored Files")
                    onClicked: generalSettings.slotIgnoreFilesEditor()
                }

                Button {
                    text: qsTranslate("OCC::GeneralSettings", "Log Settings")
                    onClicked: generalSettings.slotLogBrowser()
                }
            }
        }

        OCGroupBox {
            title: qsTranslate("OCC::GeneralSettings", "Network")

            CheckBox {
                text: qsTranslate("OCC::NetworkSettings", "Pause synchronization when the Internet connection is metered")
                leftPadding: 0
                rightPadding: 0

                checked: generalSettings.pauseSyncWhenMetered
                onToggled: {
                    if (visible)
                        generalSettings.pauseSyncWhenMetered = checked;
                }

                visible: generalSettings.supportsMetered
            }

            RowLayout {
                NetworkSettingGroup {
                    title: qsTranslate("OCC::NetworkSettings", "Download Bandwidth")

                    useLimit: generalSettings.useDownloadLimit
                    onUseLimitChanged: {
                        if (generalSettings.useDownloadLimit != useLimit)
                            generalSettings.useDownloadLimit = useLimit;
                    }
                    limit: generalSettings.downloadLimit
                    onLimitChanged: {
                        if (generalSettings.downloadLimit != limit)
                            generalSettings.downloadLimit = limit;
                    }

                    spinBoxAccessibleName: qsTranslate("OCC::NetworkSettings", "Download bandwidth in kilobytes per second")
                }

                NetworkSettingGroup {
                    title: qsTranslate("OCC::NetworkSettings", "Upload Bandwidth")

                    useLimit: generalSettings.useUploadLimit
                    onUseLimitChanged: {
                        if (generalSettings.useUploadLimit != useLimit)
                            generalSettings.useUploadLimit = useLimit;
                    }
                    limit: generalSettings.uploadLimit
                    onLimitChanged: {
                        if (generalSettings.uploadLimit != limit)
                            generalSettings.uploadLimit = limit;
                    }

                    spinBoxAccessibleName: qsTranslate("OCC::NetworkSettings", "Upload bandwidth in kilobytes per second")
                }
            }
        }
    }

    // Lets the user choose a number of days, a different value from the config file is kept
    component DaysComboBox: ComboBox {
        required property int days
        signal daysSelected(int value)

        readonly property list<int> choices: {
            let out = [5, 10, 15, 20, 30, 60, 90];
            if (days > 0 && !out.includes(days))
                out.push(days);
            return out.sort((a, b) => a - b);
        }

        model: choices
        currentIndex: choices.indexOf(days)
        displayText: days > 0 ? qsTranslate("OCC::GeneralSettings", "%1 days").arg(days) : ""
        onActivated: index => daysSelected(choices[index])
    }

    // Reusable GroupBox with three radio buttons and a SpinBox
    component NetworkSettingGroup: OCGroupBox {
        required property int useLimit
        required property int limit
        required property string spinBoxAccessibleName

        Item { // needed because of the property alias above
            ButtonGroup {
                id: buttonGroup
                onClicked: function (button) {
                    useLimit = button.value;
                }
            }
        }

        RadioButton {
            text: qsTranslate("OCC::NetworkSettings", "No limit")
            ButtonGroup.group: buttonGroup
            property int value: 0
            checked: useLimit == value
        }

        RadioButton {
            text: qsTranslate("OCC::NetworkSettings", "Limit automatically")
            ButtonGroup.group: buttonGroup
            property int value: -1
            checked: useLimit == value
            ToolTip.text: qsTranslate("OCC::NetworkSettings", "Limit to 3/4 of estimated bandwidth")
            ToolTip.visible: hovered
        }

        RowLayout {
            RadioButton {
                id: manualLimitRadio
                text: qsTranslate("OCC::NetworkSettings", "Manual limit")
                ButtonGroup.group: buttonGroup
                property int value: 1
                checked: useLimit == value
            }

            SpinBox {
                id: spinBox
                enabled: manualLimitRadio.checked
                editable: true

                Accessible.name: spinBoxAccessibleName

                from: 1
                to: 9999
                value: limit
                onValueModified: limit = value

                Binding {
                    target: spinBox.contentItem
                    property: "horizontalAlignment"
                    value: Qt.AlignLeft
                }
            }

            Label {
                text: qsTranslate("OCC::NetworkSettings", "KBytes/s")
            }
        }
    }

    Button {
        id: aboutButton
        anchors.bottom: parent.bottom
        anchors.right: parent.right

        text: qsTranslate("OCC::GeneralSettings", "About")
        onClicked: generalSettings.slotAboutButton()
    }
}
