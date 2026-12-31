# With the fix: the new test several times, then the screenshots. The tests next to it are in the gate.
set -uo pipefail
failed=0
for i in 1 2 3 4 5 6; do xvfb-run -a python3 tools/hb.py qmltest tst_ComposeSignatureKeys || failed=1; done
for theme in dark light; do for state in compose-hover compose-all; do
  out=/out/$state-$theme-1280x800.png
  for try in 1 2 3; do
    scratch=$(mktemp -d); start=$SECONDS
    TMPDIR=$scratch QML_XHR_ALLOW_FILE_READ=1 timeout 120 xvfb-run -a python3 tools/hb.py capture \
      crates/app/tests/capture/SignatureWiring.qml $out 1280 800 2>&1 | grep -v "propagateSizeHints\|tray"
    echo "capture $state $theme, try $try: $([ -s $out ] && echo made || echo none) in $((SECONDS - start)) s"
    [ -s $out ] && break
  done
  [ -s $out ] || failed=1
done; done
exit $failed
