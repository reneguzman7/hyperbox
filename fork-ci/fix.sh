# With the fix: the new tests, the tests next to them, and the screenshots.
set -euo pipefail
cargo nextest run -p hyperbox -E 'test(a_thread_can_be_deleted)' --no-tests=fail
python3 tools/hb.py build capture
xvfb-run -a python3 tools/hb.py qmltest tst_SpamDelete tst_DeleteKey tst_MultiSelect tst_ReaderMenus tst_RowSwipe
cp /fork-ci/SpamDelete.qml crates/app/tests/capture/SpamDelete.qml
trap 'rm -f crates/app/tests/capture/SpamDelete.qml' EXIT
for theme in dark light; do
  timeout 120 xvfb-run -a python3 tools/hb.py capture crates/app/tests/capture/SpamDelete.qml /out/spam-menu-$theme.png 1280 800 $theme
  test -s /out/spam-menu-$theme.png
done
