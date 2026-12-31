# With the fix: the new test several times, then the screenshots. The tests next to it are in the gate.
set -euo pipefail
for i in 1 2 3 4 5 6; do xvfb-run -a python3 tools/hb.py qmltest tst_ComposeSignatureKeys; done
for theme in dark light; do for state in compose-hover compose-all; do
  scratch=$(mktemp -d)
  TMPDIR=$scratch QML_XHR_ALLOW_FILE_READ=1 timeout 120 xvfb-run -a python3 tools/hb.py capture \
    crates/app/tests/capture/SignatureWiring.qml /out/$state-$theme-1280x800.png 1280 800
  test -s /out/$state-$theme-1280x800.png
done; done
