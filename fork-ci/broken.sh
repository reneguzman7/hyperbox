# Each part of the fix taken out on its own: the new test must fail. QML is read from the source, so no build.
set -uo pipefail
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
  if [ $code = 0 ] || ! grep -q "FAIL: " /tmp/log; then echo "::error::did not fail without: $2"; exit 1; fi
  echo "ok: fails without: $2"
}
block=crates/app/qml/ComposeSignature.qml
broken $block 'onTapped: root.forceActiveFocus(Qt.MouseFocusReason)' ''
broken $block 'if (event.accepted) removeClicked()' ''
broken crates/app/qml/ComposeFlow.qml 'if (formOf(x).signatureItem?.focusInside) editorOf(x).forceActiveFocus(Qt.OtherFocusReason)' ''
broken crates/ui/qml/overlays/ComposeForm.qml 'onAllRemoved: control.signatureItem?.removeClicked()' ''
broken crates/ui/qml/mail/InlineReply.qml 'onAllRemoved: root.signatureItem?.removeClicked()' ''
broken crates/ui/qml/mail/RichTextArea.qml 'onPressed: allSelected = false' ''
