# With the fix: the key lint, the new test, the tests next to it, and the screenshots.
set -euo pipefail
cargo nextest run -p hyperbox-keymap
python3 tools/hb.py build capture
xvfb-run -a python3 tools/hb.py qmltest tst_ComposeSignatureKeys tst_ComposeIdentities tst_ComposeRichText \
  tst_RichTextArea tst_ComposeQuote tst_ComposeWindows tst_ComposeSnippets tst_ComposeSpelling tst_ComposerInert
for theme in dark light; do for state in compose-hover compose-all; do
  scratch=$(mktemp -d)
  TMPDIR=$scratch QML_XHR_ALLOW_FILE_READ=1 timeout 120 xvfb-run -a python3 tools/hb.py capture \
    crates/app/tests/capture/SignatureWiring.qml /out/$state-$theme-1280x800.png 1280 800
  test -s /out/$state-$theme-1280x800.png
done; done
