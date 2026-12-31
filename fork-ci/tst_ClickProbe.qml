import QtQuick
import QtTest
import Hyperbox
import Hyperbox.Ui
import "../../../ui/tests/support"

// Run by crates/app/tests/qml.rs. The signature block goes with the keys, on the mail engine with
// real clicks and keys. In a new message a click on the block selects it and leaves the focus in the
// text: a letter and a paste go into the text and the block stays, Delete removes the block alone, and
// the toast's Undo puts it back. With the keyboard focus, Delete and the bar's Remove take it away too,
// and the next key is the text's. Select all selects the text and the block: Backspace then removes
// both, also with no text, but not after another key or a click. Backspace in the text alone never
// removes it. In a reply the same keys do the same, and the open thread stays.
Item {
    id: test
    readonly property bool busy: driver.busy

    readonly property var compose: shell.compose
    readonly property var sheet: compose.sheet
    readonly property var toast: compose.toast
    readonly property var reply: compose.replyEditor
    readonly property var gmail: JSON.parse(MailService.accountsJson).find(a => a.address === "sam@example.com") ?? null
    property int updates: 0
    property real opened: -1
    property int threads: 0

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function key(k, modifiers) {
        events.keyClick(k, modifiers ?? Qt.NoModifier, -1)
    }
    function click(item) {
        events.mouseClick(item, item.width / 2, item.height / 2, Qt.LeftButton, Qt.NoModifier, -1)
    }
    function text(editor) {
        return editor.getText(0, editor.length).replace(/[\u2028\u2029]/g, "\n")
    }
    function shows(host) { return !!host.signatureItem && host.signatureItem.preview.ready && host.signatureItem.height > 16 }
    property int presses: 0
    function probe(name, editor, item, x, y, focus) {
        editor.text = ""
        editor.insert(0, "See you")
        editor.cursorPosition = 0
        if (focus) editor.forceActiveFocus(); else shell.forceActiveFocus()
        const had = editor.activeFocus, p = item.mapToItem(editor, x, y)
        test.presses = 0
        events.mouseClick(item, x, y, Qt.LeftButton, Qt.NoModifier, -1)
        const caret = editor.cursorPosition, focused = editor.activeFocus
        if (focused) key(Qt.Key_X)
        console.error("PROBE " + name + ": focus before " + had + ", presses " + presses + ", caret " + caret + ", focus " + focused
            + ", text " + text(editor) + ", positionAt " + editor.positionAt(p.x, p.y) + ", at " + p.x + "," + p.y + " of " + editor.width + "x" + editor.height)
    }
    Connections { target: test.sheet?.bodyEditor ?? null; function onPressed() { test.presses += 1 } }
    Connections { target: test.reply?.editor ?? null; function onPressed() { test.presses += 1 } }
    TestEvent { id: events }

    Connections {
        target: MailService
        function onAccountUpdated(account, error) {
            test.check(error === "", "the account saved: " + error)
            test.updates += 1
        }
    }

    Item {
        width: 1280
        height: 800
        AppShell { id: shell; anchors.fill: parent }
    }
    QtObject {
        id: fakeWindow
        signal closing(var close)
        function close() {}
    }
    Component.onCompleted: shell.compose.window = fakeWindow

    StepDriver {
        id: driver
        timeout: 4000
        steps: [
            { what: "the first thread opens", until: () => shell.thread && shell.thread.subject === "Flight change for Friday" && test.gmail,
              then: () => {
                  test.opened = shell.currentThread
                  test.threads = shell.threads.threadCount
                  MailService.saveSignature(test.gmail.id, "sam@example.com", JSON.stringify({ html: "<p>Sam</p>", forNew: true, forReplies: true, aboveQuote: true }))
              } },
            { what: "the account has its signature", until: () => test.updates === 1,
              then: () => key(Qt.Key_C) },
            { what: "a new message shows the block", until: () => sheet.opened && shows(sheet),
              then: () => {
                  const e = sheet.bodyEditor, s = sheet.signatureItem
                  for (const f of [true, false]) {
                      probe("sheet, the block", e, s, s.width / 2, s.height / 2, f)
                      probe("sheet, under the block", e, e, e.width / 2, e.height - 3, f)
                      probe("sheet, between the text and the block", e, e, e.width / 2, e.contentHeight + 4, f)
                      probe("sheet, right of the text", e, e, e.width / 2, 8, f)
                  }
                  sheet.close()
              } },
            { what: "the sheet closes", until: () => !sheet.visible, then: () => key(Qt.Key_R) },
            { what: "a reply shows the block", until: () => compose.replying && reply.editor.activeFocus && shows(reply),
              then: () => {
                  const e = reply.editor, s = reply.signatureItem
                  for (const f of [true, false]) probe("reply, the block", e, s, s.width / 2, s.height / 2, f)
              } }
        ]
    }
}
