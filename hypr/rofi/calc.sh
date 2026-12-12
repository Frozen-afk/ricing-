#!/usr/bin/env bash
# rofi "Calc" mode: type an expression (2560 * 0.48, sqrt(2)^3, 15% of 80 with qalc), Enter shows the
# result, Enter on the result copies it. Uses qalc (units, currency, %) when installed, else Python math.
case "${1:-}" in
"") printf '\0message\x1fType a calculation and press Enter\n'; exit ;;
"= "*) printf '%s' "${1#= }" | wl-copy; exit ;;           # picked a result: copy it, close
esac
expr=$1
if command -v qalc >/dev/null; then
    res=$(qalc -t -- "$expr" 2>/dev/null | tail -1)
else
    res=$(python3 -I -c '
import math, sys
e = sys.argv[1].replace("^", "**").replace("×", "*").replace("÷", "/")
ns = {k: getattr(math, k) for k in dir(math) if not k.startswith("_")}
ns.update(abs=abs, round=round, min=min, max=max)
r = eval(e, {"__builtins__": {}}, ns)
print(int(r) if isinstance(r, float) and r.is_integer() else round(r, 10) if isinstance(r, float) else r)
' "$expr" 2>/dev/null)
fi
if [ -n "$res" ]; then
    printf '\0message\x1f%s\n' "$(printf '%s' "$expr" | sed 's/&/\&amp;/g; s/</\&lt;/g')"
    printf '= %s\n' "$res"
else
    printf '\0message\x1fCould not calculate that\n'
fi
