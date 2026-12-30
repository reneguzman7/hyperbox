# Each half of the fix taken out on its own: the new tests must fail, and for the right reason.
set -uo pipefail
qml=crates/app/qml/ThreadPane.qml
rust=crates/app/src/menu_actions.rs
cp $qml /tmp/fixed.qml; cp $rust /tmp/fixed.rs
restore() { cp /tmp/fixed.qml $qml; cp /tmp/fixed.rs $rust; }
trap restore EXIT
swap() { # file, text, old behavior
  python3 - "$@" <<'P'
import pathlib, sys
file, new, old = sys.argv[1:]
text = pathlib.Path(file).read_text()
assert text.count(new) == 1, f"{file}: the fixed line is not there once"
pathlib.Path(file).write_text(text.replace(new, old))
P
}
must_fail() { # expected words, command
  local words=$1; shift
  if "$@" > /tmp/log 2>&1; then cat /tmp/log; echo "::error::passed without the fix: $*"; exit 1; fi
  tail -n 40 /tmp/log
  grep -q "$words" /tmp/log || { echo "::error::failed for another reason: $*"; exit 1; }
  echo "ok: fails without the fix: $*"
}
echo "== the toolbar's old words"
swap $qml 'actions.current.canDelete ? "folder" : "trash"' 'actions.current.inTrash || actions.current.inSpam ? "trash" : "folder"' || exit 1
must_fail "FAIL: " xvfb-run -a python3 tools/hb.py qmltest tst_SpamDelete
restore
echo "== the old rule in Rust"
swap $rust '!m.folders.contains(&trash)' '!m.folders.contains(&trash) && !m.folders.contains(&FolderId(role_id(FolderRole::Spam)))' || exit 1
grep -n "FolderRole::Spam)))" $rust || exit 1
must_fail "a_thread_can_be_deleted_until_all_its_messages_are_in_the_trash" cargo nextest run -p hyperbox -E 'test(a_thread_can_be_deleted)' --no-tests=fail
grep -q "panicked at" /tmp/log || { echo "::error::the Rust test did not run"; exit 1; }
python3 tools/hb.py build capture || exit 1
must_fail "FAIL: " xvfb-run -a python3 tools/hb.py qmltest tst_SpamDelete
restore
