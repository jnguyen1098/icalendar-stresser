#!/bin/sh
set -eu

case "${1:-}" in
    "") set -- ;;
    valgrind) set -- valgrind --leak-check=full --error-exitcode=2 ;;
    *) echo "Expected no argument or valgrind" >&2; exit 2 ;;
esac

# Both checkouts are read-only. Rebuild from the current sources on every run.
mkdir -p parser/bin lib bin
cp -R /parser/Makefile /parser/include /parser/src parser/
cp -R /stresser/Makefile /stresser/include /stresser/src .
mkdir bin/TEST
for dir in /stresser/bin/TEST/*; do
    [ "${dir##*/}" = WRITECALEXPORTS ] || cp -R "$dir" bin/TEST/
done
make -C parser
cp libfinal.so lib/
make

cd bin
export LD_LIBRARY_PATH=../lib
status=0
for suite in A1m1 A2m1 A2m2 A2m2v; do
    printf '\n--- %s ---\n' "$suite"
    if ! "$@" "./$suite" > result; then
        echo "$suite execution failed" >&2
        status=1
    fi
    # The original binaries return zero even on failed assertions.
    case "$suite" in
        A1m1)
            passed=$(grep -c 'GOOD:' result || true)
            echo "Parsing: $passed / 81"
            grep 'BAD:' result || true
            [ "$passed" -eq 81 ] && ! grep -q 'BAD:' result || status=1
            ;;
        A2m1)
            passed=$(grep -c '^MATCH :' result || true)
            echo "Round trips: $passed / 19"
            grep -E 'NO MATCH|Could not|Error:' result || true
            [ "$passed" -eq 19 ] || status=1
            ;;
        A2m2)
            grep -E 'BAD  :|FATAL|total score' result || true
            grep -q 'total score was 5478 / 5478 ' result || status=1
            ;;
        A2m2v)
            cat result
            grep -q 'INV_EVENT returned' result || status=1
            ;;
    esac
done
exit "$status"
