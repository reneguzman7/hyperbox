# Each part of the fix taken out on its own: the new test must fail. QML is read from the source, so no build.
set -uo pipefail
missed=0
# A failure below means something only if the test passes with the whole fix.
xvfb-run -a python3 tools/hb.py qmltest tst_ComposeSignatureKeys || exit 1
broken() { # file, text, instead
  cp "$1" /tmp/fixed.qml
  python3 - "$@" <<'P' || exit 1
import pathlib, sys
file, new, old = sys.argv[1:]
text = pathlib.Path(file).read_text()
assert text.count(new) == 1, f"{file}: the fixed text is not there once"
pathlib.Path(file).write_text(text.replace(new, old))
P
  xvfb-run -a python3 tools/hb.py qmltest tst_ComposeSignatureKeys > /tmp/log 2>&1; code=$?
  cp /tmp/fixed.qml "$1"
  tail -n 15 /tmp/log
  if [ $code = 0 ] || ! grep -q "FAIL: " /tmp/log; then echo "::error::did not fail without: $2"; missed=1; else echo "ok: fails without: $2"; fi
}
block=crates/app/qml/ComposeSignature.qml
form=crates/ui/qml/overlays/ComposeForm.qml
reply=crates/ui/qml/mail/InlineReply.qml
area=crates/ui/qml/mail/RichTextArea.qml
# The bug of the review: a click gives the block the focus, and what is typed is lost.
broken $block 'root.clicked() }' 'root.forceActiveFocus() }'
broken $block 'if (!bar.visible || !bar.contains(bar.mapFromItem(root, point.position))) root.clicked()' 'root.clicked()'
broken $block 'if (event.accepted) removeClicked()' ''
broken crates/app/qml/ComposeFlow.qml 'if (formOf(x).signatureItem?.focusInside) editorOf(x).forceActiveFocus(Qt.OtherFocusReason)' ''
broken $form 'bodyEdit.selectBlock()' ''
broken $form $'bodyEdit.cursorPosition = bodyEdit.length\n                            bodyEdit.selectBlock()' 'bodyEdit.selectBlock()'
broken $form 'onBlockRemoved: control.signatureItem?.removeClicked()' ''
broken $reply 'function onClicked() { body.selectBlock() }' ''
broken $reply 'onBlockRemoved: root.signatureItem?.removeClicked()' ''
broken $area 'onPressed: blockSelected = false' ''
exit $missed
