# Where does a click on the signature leave the caret: with this branch, and on the project's main?
set -uo pipefail
cp /fork-ci/tst_ClickProbe.qml crates/app/tests/qml/
echo "== this branch"; xvfb-run -a python3 tools/hb.py qmltest tst_ClickProbe
git checkout -q "$(git merge-base HEAD origin/main)" -- crates/app/qml crates/ui/qml
echo "== main"; xvfb-run -a python3 tools/hb.py qmltest tst_ClickProbe
exit 0
