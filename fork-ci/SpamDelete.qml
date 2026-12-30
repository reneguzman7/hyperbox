import QtQuick
import Hyperbox
import Hyperbox.Ui
import "../../../ui/tests/support"

// Three demo threads in Spam and the menu of the open one, with Delete.
Item {
    id: test
    readonly property bool busy: driver.busy
    readonly property var actions: shell.readerActions
    property var spam: []
    property double mark: 0
    QtObject { id: fakeWindow; signal closing(var event); function close() {} }
    Component.onCompleted: shell.compose.window = fakeWindow
    AppShell { id: shell; anchors.fill: parent }
    function row(item, id) {
        if (!item || !item.visible) return null
        if (item.model?.threadId === id && item.subject !== undefined) return item
        for (const c of item.children) { const hit = row(c, id); if (hit) return hit }
        return null
    }
    function gone(i) { return shell.threads.rowOf(test.spam[i]) < 0 }
    StepDriver {
        id: driver
        timeout: 10000
        steps: [
            { until: () => shell.thread !== null && shell.threads.threadCount > 3,
              then: () => { test.spam = [0, 1, 2].map(i => shell.threads.threadId(i)); actions.runOpen(test.spam[0], "spam") } },
            { until: () => gone(0), then: () => actions.runOpen(test.spam[1], "spam") },
            { until: () => gone(1), then: () => actions.runOpen(test.spam[2], "spam") },
            { until: () => gone(2), then: () => { shell.toast.dismiss(); shell.go(-1, "spam", "") } },
            { until: () => test.spam.every(id => shell.threads.rowOf(id) >= 0) && shell.thread !== null && !shell.toast.visible,
              then: () => actions.showThread(shell.currentThread, row(shell.listPane.listView, shell.currentThread), 180, 40, false) },
            { until: () => actions.menu.opened, then: () => test.mark = Date.now() },
            { until: () => Date.now() - test.mark > 900 },
        ]
    }
}
