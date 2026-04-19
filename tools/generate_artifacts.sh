#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

OUT_DIR="$ROOT/screenshots"
mkdir -p "$OUT_DIR"

export PES_AUTHOR="nishant n aralaguppe <PES1UG24AM179>"

render() {
    python3 "$ROOT/tools/render_terminal_png.py" "$1" "$2"
}

capture_cmd() {
    local outfile="$1"
    shift
    {
        printf '$'
        for arg in "$@"; do
            printf ' %q' "$arg"
        done
        printf '\n'
        "$@"
    } >"$outfile" 2>&1
}

make all >/dev/null

# Phase 1
capture_cmd "$OUT_DIR/1A_test_objects.txt" ./test_objects
capture_cmd "$OUT_DIR/1B_objects_find.txt" find .pes/objects -type f

# Phase 2
capture_cmd "$OUT_DIR/2A_test_tree.txt" ./test_tree
rm -rf .pes src hello.txt
mkdir -p src
printf 'root\n' > hello.txt
printf 'int main(void) { return 0; }\n' > src/main.c
./pes init >/dev/null
./pes add hello.txt src/main.c >/dev/null
./pes commit -m "Create tree object sample" >/dev/null
TREE_FILE="$(find .pes/objects -type f | sort | while read -r path; do
    if python3 -c "from pathlib import Path; import sys; data = Path(sys.argv[1]).read_bytes(); sys.exit(0 if data.startswith(b'tree ') else 1)" "$path"; then
        printf '%s\n' "$path"
        break
    fi
done)"
{
    printf '$ xxd %q | head -20\n' "$TREE_FILE"
    xxd "$TREE_FILE" | head -20
} >"$OUT_DIR/2B_tree_xxd.txt"

# Phase 3
rm -rf .pes file1.txt file2.txt hello.txt bye.txt file.txt
{
    printf '$ ./pes init\n'
    ./pes init
    printf '$ printf "hello\\n" > file1.txt\n'
    printf 'hello\n' > file1.txt
    printf '$ printf "world\\n" > file2.txt\n'
    printf 'world\n' > file2.txt
    printf '$ ./pes add file1.txt file2.txt\n'
    ./pes add file1.txt file2.txt
    printf '$ ./pes status\n'
    ./pes status
} >"$OUT_DIR/3A_status_sequence.txt" 2>&1
capture_cmd "$OUT_DIR/3B_index_contents.txt" cat .pes/index

# Phase 4
rm -rf .pes hello.txt bye.txt file1.txt file2.txt file.txt
{
    printf '$ ./pes init\n'
    ./pes init
    printf '$ printf "Hello\\n" > hello.txt\n'
    printf 'Hello\n' > hello.txt
    printf '$ ./pes add hello.txt\n'
    ./pes add hello.txt
    printf '$ ./pes commit -m "Initial commit"\n'
    ./pes commit -m "Initial commit"
    printf '$ printf "World\\n" >> hello.txt\n'
    printf 'World\n' >> hello.txt
    printf '$ ./pes add hello.txt\n'
    ./pes add hello.txt
    printf '$ ./pes commit -m "Add world"\n'
    ./pes commit -m "Add world"
    printf '$ printf "Goodbye\\n" > bye.txt\n'
    printf 'Goodbye\n' > bye.txt
    printf '$ ./pes add bye.txt\n'
    ./pes add bye.txt
    printf '$ ./pes commit -m "Add farewell"\n'
    ./pes commit -m "Add farewell"
    printf '$ ./pes log\n'
    ./pes log
} >"$OUT_DIR/4A_commit_log.txt" 2>&1

{
    printf '$ find .pes -type f | sort\n'
    find .pes -type f | sort
} >"$OUT_DIR/4B_pes_files.txt" 2>&1

{
    printf '$ cat .pes/refs/heads/main\n'
    cat .pes/refs/heads/main
    printf '\n$ cat .pes/HEAD\n'
    cat .pes/HEAD
} >"$OUT_DIR/4C_refs.txt" 2>&1

capture_cmd "$OUT_DIR/final_integration.txt" make test-integration

for txt in "$OUT_DIR"/*.txt; do
    render "$txt" "${txt%.txt}.png"
done
