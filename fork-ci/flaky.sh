# Without this branch: does tst_ComposeIdentities already fail now and then on the project's main?
set -uo pipefail
git checkout -q --detach "$(git merge-base HEAD origin/main)"
failed=0
for i in $(seq 15); do
  xvfb-run -a python3 tools/hb.py qmltest tst_ComposeIdentities > /tmp/log 2>&1 || { failed=$((failed + 1)); cat /tmp/log; }
done
echo "tst_ComposeIdentities without this branch: $failed of 15 runs failed"
