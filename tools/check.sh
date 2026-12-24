#!/usr/bin/env bash
# Every check that runs without Studio, four at a time. Prints only what fails, then one line; exits 1 on any failure.
# Everything is found by listing the folders, so no check can be forgotten.
cd "$(dirname "$0")/.." || exit 1
OUT=$(mktemp -d); export OUT
dirs=()
for d in src tests tools models judge; do [[ -d $d ]] && dirs+=("$d"); done
rojo=rojo
rojo --version >/dev/null 2>&1 || rojo=$(ls "$HOME"/.rokit/tool-storage/rojo-rbx/rojo/*/rojo 2>/dev/null | tail -n 1)

checks() {
    echo "python3 -I tools/fnlen.py $(find "${dirs[@]}" -name node_modules -prune -o \( -name '*.luau' -o -name '*.py' \) -print | tr '\n' ' ')"
    echo lint
    find "${dirs[@]}" -name node_modules -prune -o \( -name '*_test.py' -o -name 'test_*.py' \) -print | sed 's/^/python3 -B /'
    find tests -maxdepth 1 -name '*.spec.luau' | sort | sed 's/^/lune run /'
    echo "${rojo:-rojo} build default.project.json -o $OUT/check.rbxlx"
}

# selene downloads Roblox's API list once; where it cannot, the lint is skipped out loud, not passed.
lint() {
    command -v selene >/dev/null || return 3
    out=$(selene src 2>&1) && return
    echo "$out"
    [[ $out == *"Could not collect standard library"* ]] && return 3
    return 1
}

one() {
    log="$OUT/$(echo "$1" | cksum | tr ' ' _).log"
    $1 >"$log" 2>&1
    code=$?
    ((code == 0)) && return
    if ((code == 3)) && [[ $1 == lint ]]; then
        echo "SKIPPED selene: not installed, or no network for Roblox's API list"
        touch "$log.skipped"
        return
    fi
    printf '%s\n' "FAIL ${1:0:100}  ($log)" "$(tail -n 8 "$log")"
    touch "$log.failed"
}
export -f one lint

checks >"$OUT/list"
tr '\n' '\0' <"$OUT/list" | xargs -0 -P 4 -I{} bash -c 'one "$1"' _ {}
status=$?
total=$(wc -l <"$OUT/list")
failed=$(find "$OUT" -name '*.failed' | wc -l)
if ((status != 0 || failed != 0)); then
    echo "$failed of $total checks FAILED, logs in $OUT"
    exit 1
fi
skipped=$(find "$OUT" -name '*.skipped' | wc -l)
rm -rf "$OUT"
echo "all $((total - skipped)) offline checks passed, $skipped skipped"
