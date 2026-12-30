import QtQuick
import QtTest
import Hyperbox
import Hyperbox.Ui
import "../../../ui/tests/support"

// Run by crates/app/tests/qml.rs. Delete in Spam moves to the Trash, as in any other folder: from
// the thread's menu, the reader's toolbar, the key and the selection. Undo brings the thread back
// to Spam. In the Trash, Delete is not offered.
Item {
    id: test
    width: 1280
    height: 800
    readonly property bool busy: driver.busy
    readonly property var actions: shell.readerActions
    readonly property var view: shell.listPane.listView
    readonly property var toolbar: shell.readerPane.toolbar
    property var spam: []
    property real target: -1

    TestEvent { id: input }
    QtObject { id: fakeWindow; signal closing(var event); function close() {} }
    Component.onCompleted: shell.compose.window = fakeWindow
    AppShell { id: shell; anchors.fill: parent }

    function check(ok, what) { if (!ok) console.error("FAIL: " + what) }
    function key(k) { input.keyClick(k, Qt.NoModifier, -1) }
    function click(c, which = Qt.LeftButton) {
        input.mouseClick(c, c.width / 2, c.height / 2, which, Qt.NoModifier, -1)
    }
    function find(item, predicate) {
        if (!item || !item.visible) return null
        if (predicate(item)) return item
        for (const child of item.children) {
            const result = find(child, predicate)
            if (result) return result
        }
        return null
    }
    function button(item, name) { return find(item, c => c.clicked !== undefined && c.text === name) }
    function row(id) { return find(view, c => c.model?.threadId === id && c.subject !== undefined) }
    function menuItem(id) {
        for (let i = 0; i < actions.menu.count; i++)
            if (actions.menu.itemAt(i).entry?.id === id) return actions.menu.itemAt(i)
        return null
    }
    // The open thread, with the answer its toolbar shows.
    function open() { return shell.thread !== null && actions.current?.id === shell.currentThread }
    function inSpam(id) { return shell.mailbox === "spam" && shell.threads.rowOf(id) >= 0 }

    StepDriver {
        id: driver
        timeout: 4000
        steps: [
            { what: "the Inbox opens", until: () => open() && shell.threads.threadCount > 3,
              then: () => {
                  test.spam = [0, 1, 2].map(i => shell.threads.threadId(i))
                  actions.runOpen(test.spam[0], "spam")
              } },
            { what: "the first thread goes to Spam", until: () => shell.threads.rowOf(test.spam[0]) < 0,
              then: () => actions.runOpen(test.spam[1], "spam") },
            { what: "the second thread goes to Spam", until: () => shell.threads.rowOf(test.spam[1]) < 0,
              then: () => actions.runOpen(test.spam[2], "spam") },
            { what: "the third thread goes to Spam", until: () => shell.threads.rowOf(test.spam[2]) < 0,
              then: () => shell.go(-1, "spam", "") },
            { what: "Spam opens with the three threads", until: () => test.spam.every(inSpam) && open(),
              then: () => {
                  check(button(toolbar, "Delete") !== null, "the toolbar has Delete")
                  check(button(toolbar, "Delete forever") === null, "it moves to the Trash, so it does not read Delete forever")
                  test.target = shell.currentThread
                  click(row(test.target), Qt.RightButton)
              } },
            { what: "the thread's menu has Delete", until: () => actions.menu.opened && menuItem("delete") !== null,
              then: () => click(menuItem("delete")) },
            { what: "the menu's Delete deletes the thread", until: () => shell.threads.rowOf(test.target) < 0 && !actions.menu.visible,
              then: () => {
                  check(shell.toast.message === "Moved 1 thread to Trash" && shell.toast.action === "Undo", "the toast offers Undo, got " + shell.toast.message)
                  key(Qt.Key_Z)
              } },
            { what: "Z brings the thread back to Spam", until: () => inSpam(test.target) && open(),
              then: () => {
                  test.target = shell.currentThread
                  key(Qt.Key_Delete)
              } },
            { what: "the key deletes the open thread", until: () => shell.threads.rowOf(test.target) < 0 && open(),
              then: () => {
                  test.target = shell.currentThread
                  click(button(toolbar, "Delete"))
              } },
            { what: "the toolbar's Delete deletes the open thread", until: () => shell.threads.rowOf(test.target) < 0 && shell.threads.threadCount === 1,
              then: () => shell.toast.actionClicked() },
            { what: "Undo brings that thread back", until: () => inSpam(test.target) && shell.threads.threadCount === 2,
              then: () => {
                  shell.threads.toggleChecked(0)
                  shell.threads.toggleChecked(1)
                  key(Qt.Key_Delete)
              } },
            { what: "the key deletes the two checked threads", until: () => shell.threads.threadCount === 0 && shell.toast.message === "Moved 2 threads to Trash",
              then: () => shell.go(-1, "trash", "") },
            { what: "the Trash has the three threads", until: () => shell.mailbox === "trash" && test.spam.every(id => shell.threads.rowOf(id) >= 0) && open(),
              then: () => {
                  check(button(toolbar, "Delete") === null && button(toolbar, "Delete forever") === null, "in the Trash the toolbar has no Delete")
              } },
        ]
    }
}
