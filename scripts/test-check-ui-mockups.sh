#!/usr/bin/env bash
# Tries scripts/check-ui-mockups.sh on small throwaway repositories.
set -euo pipefail
check="$(cd "$(dirname "$0")" && pwd)/check-ui-mockups.sh"
fail=0
run() { # name, expected exit, then commands that make the branch's change
  local name=$1 want=$2; shift 2
  local dir; dir=$(mktemp -d)
  (
    cd "$dir"
    git init -q -b main && git config user.email t@t && git config user.name t
    mkdir -p scripts mac/App server/src design/mockups/v1 && cp "$check" scripts/
    echo "struct V {}" > mac/App/Views.swift; echo "const x = 1" > server/src/app.js
    echo "# mockups" > design/mockups/v1/index.md
    git add -A && git commit -qm base && git checkout -qb feat
    eval "$@"
    git add -A && git commit -qm change
    set +e; scripts/check-ui-mockups.sh main >/dev/null 2>&1; got=$?; set -e
    [ "$got" = "$want" ] && echo "ok   $name" || { echo "FAIL $name (exit $got, wanted $want)"; exit 1; }
  ) || fail=1
  rm -rf "$dir"
}
run "a screen change without a mockup fails" 1 'echo "struct W {}" >> mac/App/Views.swift'
run "a screen change with an approval line passes" 0 'echo "struct W {}" >> mac/App/Views.swift; echo "Approved by Aman Dalmia on 2026-12-25" >> design/mockups/v1/index.md'
run "a server page change without a mockup fails" 1 "echo \"const p = '<h1>Hi</h1>'\" >> server/src/app.js"
run "a server logic change needs no mockup" 0 'echo "const y = 2" >> server/src/app.js'
run "a mockup edit without an approval line does not count" 1 'echo "struct W {}" >> mac/App/Views.swift; echo "draft" >> design/mockups/v1/index.md'
run "a long screen change with an approval line passes" 0 'for i in $(seq 1 20000); do echo "// line $i <div>"; done >> mac/App/Views.swift; echo "Approved by Aman Dalmia on 2026-12-25" > design/mockups/v1/index.md; for i in $(seq 1 20000); do echo "line $i"; done >> design/mockups/v1/index.md'
exit $fail
