# Does a click on the bar's buttons also count as a click on the block? The tap says so itself, so
# it is seen too when the button takes the block away.
set -uo pipefail
python3 - <<'P'
import pathlib
p = pathlib.Path("crates/app/qml/ComposeSignature.qml"); s = p.read_text()
a = "onTapped: root.clicked()"; assert s.count(a) == 1
p.write_text(s.replace(a, 'onTapped: { console.error("PROBE tap on the block"); root.clicked() }'))
p = pathlib.Path("crates/app/tests/qml/tst_ComposeSignatureKeys.qml"); s = p.read_text()
a = "then: () => click(sheet.signatureItem.removeButton) }"; assert s.count(a) == 1
p.write_text(s.replace(a, """then: () => {
    const b = sheet.signatureItem
    console.error("PROBE before Edit"); click(b.editButton)
    console.error("PROBE before the block"); click(b)
    console.error("PROBE before Remove"); click(b.removeButton)
    console.error("PROBE after Remove") } }"""))
P
xvfb-run -a python3 tools/hb.py qmltest tst_ComposeSignatureKeys | grep "PROBE\|FAIL"
exit 0
