#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
compiler=${MOIL:-moil}
work=$(mktemp -d "$PWD/sample/test.XXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 2' HUP INT TERM
printf 'root.package=sample\nlibrary.paths=../..,../../../mills-di,../../../mills-core\n' > "$work/moilang.properties"
(cd codegen && "$compiler" build Generate.moi -o "$work/generate.mlbc")
generate() { "$compiler" "$work/generate.mlbc" run "$1"; }
for input in sample/*.moi.in; do
    generate "$input" > "$work/Main.moi"
    (cd "$work" && "$compiler" run Main.moi)
done
reject() {
    sed "$1" sample/Users.moi.in > "$work/invalid.in"
    if generate "$work/invalid.in" > "$work/error"; then exit 1; fi
    grep -F "$2" "$work/error"
}
reject 's/store: UserRepository/store: Missing/g' 'Missing dependency'
reject 's/store: UserRepository/store: Users/g' 'Dependency cycle'
reject 's/id: string/id: int32/' 'expected parameters'
reject 's/@PostMapping("\/")/@GetMapping("\/:id")/' 'Duplicate route'
