#!/bin/sh
# Write the module a Lingua declaration describes, as Idyll source.
#
#   scripts/generate.sh KIND DECLARATION OUTPUT
#
# KIND is which declaration it is (`database`, `syntax`, or `lingua` for a
# file of `syntax`, `lang` and `pass` declarations in order); DECLARATION is the
# file holding it, written as the README shows; OUTPUT is the `.idl` module
# to write, which is then formatted. Check the output in, and run this again
# whenever the declaration changes.

set -eu

if [ "$#" -ne 3 ]; then
    echo "usage: $0 KIND DECLARATION OUTPUT" >&2
    exit 2
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
case "$2" in /*) from="$2" ;; *) from="$PWD/$2" ;; esac
case "$3" in /*) to="$3" ;; *) to="$PWD/$3" ;; esac

idyll="${IDYLL:-idyll}"
(cd "$root/scripts/generate" && "$idyll" run -- "$1" "$from" "$to")
"$idyll" fmt "$to" >/dev/null 2>&1 || true
