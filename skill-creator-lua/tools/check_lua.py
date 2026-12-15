#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
check_lua.py - Verificador estructural de scripts Lua/Luau para Roblox (Delta).

QUE HACE (es la "pasada A" de la verificacion):
  * Tokeniza el archivo (cadenas, comentarios, cadenas largas, cadenas con `backticks` de Luau).
  * Comprueba que function / if / do / for / while / repeat esten cerrados con end / until.
  * Comprueba parentesis, corchetes y llaves.
  * Detecta errores tipicos de quien viene de otros lenguajes: !=  &&  ||  ++  //comentario  /* */
  * Avisa de malas practicas que cuelgan o rompen scripts en Delta:
      wait() / spawn() / delay() obsoletos, `while true do` sin espera,
      loadstring / HttpGet sin pcall, demasiados `local` en un mismo nivel.

QUE NO HACE:
  * No es un compilador de Luau: no revisa tipos, nombres de variables ni APIs de Roblox.
    Eso se cubre en las pasadas B y C (ver references/verification.md).
  * Las if-expresiones de Luau (`local a = if x then 1 else 2`) se admiten, pero un
    bloque `function ... end` metido dentro de una if-expresion puede dar falsos avisos.

USO:
  python3 check_lua.py script.lua [otro.lua ...] [--strict]
  python3 check_lua.py --selftest

Codigo de salida: 0 = sin errores, 1 = hay errores (o avisos si usas --strict).
"""
import re
import sys

KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if",
    "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while",
}
OPS3 = ("...", "//=", "..=")
OPS2 = ("==", "~=", "<=", ">=", "..", "::", "->", "+=", "-=", "*=", "/=", "%=", "^=", "//")
SINGLE = set("+-*/%^#<>=(){}[];:,.&|~?@")
EXPR_PREV_OPS = {
    "=", "(", ",", "{", "[", "+", "-", "*", "/", "%", "^", "..", "==", "~=", "<", ">",
    "<=", ">=", "#", "+=", "-=", "*=", "/=", "..=", "//",
}
EXPR_PREV_KW = {"return", "and", "or", "not"}
WAIT_NAMES = {"wait", "Wait", "yield", "sleep"}
LOCAL_WARN_LIMIT = 150

LONG_OPEN = re.compile(r"\[(=*)\[")
NUM = re.compile(
    r"0[xX][0-9a-fA-F_]+|0[bB][01_]+|(?:\d[\d_]*(?:\.[\d_]*)?|\.\d[\d_]*)(?:[eE][+-]?\d+)?"
)
NAME = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


class Tok:
    __slots__ = ("kind", "val", "line")

    def __init__(self, kind, val, line):
        self.kind, self.val, self.line = kind, val, line


def tokenize(src):
    toks, errs = [], []
    i, n, line = 0, len(src), 1
    while i < n:
        c = src[i]
        if c == "\n":
            line += 1
            i += 1
            continue
        if c in " \t\r\f\v":
            i += 1
            continue

        # ---- comentarios ----
        if src.startswith("--", i):
            m = LONG_OPEN.match(src, i + 2)
            if m:
                close = "]" + m.group(1) + "]"
                j = src.find(close, m.end())
                if j == -1:
                    errs.append((line, "comentario largo `--[[` sin cerrar"))
                    return toks, errs
                line += src.count("\n", i, j)
                i = j + len(close)
            else:
                j = src.find("\n", i)
                i = n if j == -1 else j
            continue

        # ---- cadenas largas [[ ... ]] ----
        if c == "[":
            m = LONG_OPEN.match(src, i)
            if m:
                close = "]" + m.group(1) + "]"
                j = src.find(close, m.end())
                if j == -1:
                    errs.append((line, "cadena larga `[[` sin cerrar"))
                    return toks, errs
                toks.append(Tok("str", "", line))
                line += src.count("\n", i, j)
                i = j + len(close)
                continue

        # ---- cadenas "..." y '...' ----
        if c in "\"'":
            quote, j, start_line = c, i + 1, line
            while j < n:
                ch = src[j]
                if ch == "\\":
                    if j + 1 < n and src[j + 1] == "\n":
                        line += 1
                    j += 2
                    continue
                if ch == "\n" or ch == quote:
                    break
                j += 1
            if j >= n or src[j] != quote:
                errs.append((start_line, "cadena sin cerrar (falta %s)" % quote))
                i = j
                continue
            toks.append(Tok("str", src[i + 1:j], start_line))
            i = j + 1
            continue

        # ---- cadenas con backticks (Luau) ----
        if c == "`":
            j, start_line = i + 1, line
            while j < n and src[j] != "`":
                if src[j] == "\\":
                    j += 1
                elif src[j] == "\n":
                    line += 1
                j += 1
            if j >= n:
                errs.append((start_line, "cadena con ` sin cerrar"))
                return toks, errs
            toks.append(Tok("str", "", start_line))
            i = j + 1
            continue

        # ---- numeros ----
        if c.isdigit() or (c == "." and i + 1 < n and src[i + 1].isdigit() and not src.startswith("..", i)):
            m = NUM.match(src, i)
            if m:
                toks.append(Tok("num", m.group(0), line))
                i = m.end()
                continue

        # ---- identificadores / palabras clave ----
        m = NAME.match(src, i)
        if m and (c.isalpha() or c == "_") and c.isascii():
            word = m.group(0)
            toks.append(Tok("kw" if word in KEYWORDS else "name", word, line))
            i = m.end()
            continue

        # ---- errores tipicos de otros lenguajes ----
        if src.startswith("!=", i):
            errs.append((line, "`!=` no existe en Lua: usa `~=`"))
            i += 2
            continue
        if src.startswith("&&", i):
            errs.append((line, "`&&` no existe en Lua: usa `and`"))
            i += 2
            continue
        if src.startswith("||", i):
            errs.append((line, "`||` no existe en Lua: usa `or`"))
            i += 2
            continue
        if src.startswith("++", i):
            errs.append((line, "`++` no existe en Lua: usa `x += 1`"))
            i += 2
            continue
        if src.startswith("/*", i):
            errs.append((line, "`/* */` no es un comentario en Lua: usa `--` o `--[[ ]]`"))
            i += 2
            continue

        # ---- operadores ----
        three, two = src[i:i + 3], src[i:i + 2]
        if three in OPS3:
            op = three
        elif two in OPS2:
            op = two
        elif c in SINGLE:
            op = c
        else:
            errs.append((line, "caracter no valido fuera de una cadena: %r" % c))
            i += 1
            continue
        if op == "//" and (not toks or toks[-1].line < line):
            errs.append((line, "linea que empieza con `//`: en Lua los comentarios son `--`"))
        toks.append(Tok("op", op, line))
        i += len(op)
    return toks, errs


def analyze(toks):
    errs, warns = [], []
    stack = []            # bloques abiertos
    brackets = []         # ( [ {
    funcs = [{"line": 1, "locals": 0}]   # contador de `local` por funcion (0 = nivel principal)
    expr_if = 0           # if-expresiones abiertas (Luau)
    last_else_expr = False
    pairs_ = {")": "(", "]": "[", "}": "{"}

    for idx, t in enumerate(toks):
        k, v, ln = t.kind, t.val, t.line
        prev = toks[idx - 1] if idx else None
        else_expr_prev, last_else_expr = last_else_expr, False

        if k == "op":
            if v in "([{":
                brackets.append((v, ln))
            elif v in ")]}":
                if not brackets:
                    errs.append((ln, "`%s` sin su apertura" % v))
                else:
                    op, oln = brackets.pop()
                    if op != pairs_[v]:
                        errs.append((ln, "`%s` no coincide con `%s` abierto en la linea %d" % (v, op, oln)))
            continue

        if k == "name":
            is_member = prev is not None and prev.kind == "op" and prev.val in (".", ":")
            nxt = toks[idx + 1] if idx + 1 < len(toks) else None
            call = nxt is not None and nxt.kind == "op" and nxt.val == "("
            if v in ("wait", "spawn", "delay") and call and not is_member and not (prev is not None and prev.kind == "kw"):
                warns.append((ln, "`%s()` esta obsoleto: usa `task.%s()`" % (v, "wait" if v == "wait" else v)))
            if v in ("loadstring", "HttpGet") and not is_member or v == "HttpGet":
                window = toks[max(0, idx - 12):idx]
                if not any(w.kind == "name" and w.val == "pcall" for w in window):
                    warns.append((ln, "`%s` sin `pcall` cerca: si la red falla, el script entero se cae" % v))
            continue

        if k != "kw":
            continue

        if v == "function":
            stack.append({"k": "function", "line": ln})
            funcs.append({"line": ln, "locals": 0})
        elif v == "local":
            funcs[-1]["locals"] += 1
        elif v == "if":
            is_expr = False
            if prev is not None:
                if prev.kind == "op" and prev.val in EXPR_PREV_OPS:
                    is_expr = True
                elif prev.kind == "kw" and prev.val in EXPR_PREV_KW:
                    is_expr = True
                elif prev.kind == "kw" and prev.val == "else" and else_expr_prev:
                    is_expr = True
            if is_expr:
                expr_if += 1
            else:
                stack.append({"k": "if", "line": ln, "need": "then"})
        elif v == "then":
            if stack and stack[-1]["k"] == "if" and stack[-1].get("need") == "then":
                stack[-1]["need"] = None
        elif v == "elseif":
            if expr_if == 0:
                if not stack or stack[-1]["k"] != "if":
                    errs.append((ln, "`elseif` fuera de un bloque `if`"))
                else:
                    if stack[-1].get("need"):
                        errs.append((ln, "falta `then` en el `if` de la linea %d" % stack[-1]["line"]))
                    stack[-1]["need"] = "then"
        elif v == "else":
            if expr_if > 0:
                expr_if -= 1
                last_else_expr = True
            elif not stack or stack[-1]["k"] != "if":
                errs.append((ln, "`else` fuera de un bloque `if`"))
            elif stack[-1].get("need"):
                errs.append((ln, "falta `then` en el `if` de la linea %d" % stack[-1]["line"]))
        elif v in ("for", "while"):
            inf = False
            if v == "while" and idx + 2 < len(toks):
                inf = toks[idx + 1].val == "true" and toks[idx + 2].val == "do"
            stack.append({"k": v, "line": ln, "need": "do", "inf": inf, "start": idx})
        elif v == "do":
            if stack and stack[-1]["k"] in ("for", "while") and stack[-1].get("need") == "do":
                stack[-1]["need"] = None
            else:
                stack.append({"k": "do", "line": ln})
        elif v == "repeat":
            stack.append({"k": "repeat", "line": ln})
        elif v == "until":
            if not stack or stack[-1]["k"] != "repeat":
                errs.append((ln, "`until` sin su `repeat`"))
            else:
                stack.pop()
        elif v == "end":
            if not stack:
                errs.append((ln, "`end` de mas: no hay ningun bloque abierto"))
                continue
            top = stack.pop()
            if top["k"] == "repeat":
                errs.append((ln, "el `repeat` de la linea %d se cierra con `until`, no con `end`" % top["line"]))
                continue
            if top.get("need"):
                errs.append((ln, "falta `%s` en el bloque `%s` de la linea %d" % (top["need"], top["k"], top["line"])))
            if top["k"] == "function":
                info = funcs.pop()
                if info["locals"] >= LOCAL_WARN_LIMIT:
                    warns.append((info["line"], "la funcion tiene %d `local` (limite de Lua: 200 activos): agrupa en tablas" % info["locals"]))
            if top.get("inf"):
                body = toks[top["start"]:idx]
                if not any(b.kind == "name" and b.val in WAIT_NAMES for b in body):
                    warns.append((top["line"], "`while true do` sin `task.wait()` dentro: congela Roblox/Delta"))

    for blk in stack:
        errs.append((blk["line"], "el bloque `%s` abierto aqui nunca se cierra" % blk["k"]))
    for br, bl in brackets:
        errs.append((bl, "`%s` abierto aqui nunca se cierra" % br))
    if funcs and funcs[0]["locals"] >= LOCAL_WARN_LIMIT:
        warns.append((1, "el nivel principal tiene %d `local` (limite de Lua: 200 activos): agrupa en tablas" % funcs[0]["locals"]))
    return errs, warns


def check_source(src):
    toks, errs = tokenize(src)
    a_errs, warns = analyze(toks) if not any("sin cerrar" in e[1] and ("comentario" in e[1] or "larga" in e[1]) for e in errs) else ([], [])
    return sorted(errs + a_errs), sorted(warns)


def check_file(path, strict=False):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            src = fh.read()
    except (OSError, UnicodeDecodeError) as exc:
        print("%s: [ERROR] no se pudo leer: %s" % (path, exc))
        return 1
    errs, warns = check_source(src)
    for ln, msg in errs:
        print("%s:%d: [ERROR] %s" % (path, ln, msg))
    for ln, msg in warns:
        print("%s:%d: [AVISO] %s" % (path, ln, msg))
    status = "OK" if not errs and not (strict and warns) else "FALLA"
    print("%s -> %s (%d errores, %d avisos)" % (path, status, len(errs), len(warns)))
    return 1 if errs or (strict and warns) else 0


SELFTEST = [
    ("funcion valida", "local function f() if x then return 1 end end", None, None),
    ("falta end", "local function f() if x then return 1 end", "nunca se cierra", None),
    ("end de mas", "local x = 1 end", "de mas", None),
    ("!= invalido", "if a != b then end", "~=", None),
    ("&& invalido", "if a && b then end", "and", None),
    ("++ invalido", "i++", "x += 1", None),
    ("comentario JS", "// hola", "`//`", None),
    ("cadena sin cerrar", 'print("hola)', "sin cerrar", None),
    ("falta do", "for i = 1, 3 print(i) end", "falta `do`", None),
    ("falta then", "if x print(1) end", "falta `then`", None),
    ("parentesis sin cerrar", "print((1)", "nunca se cierra", None),
    ("bucle sin espera", "while true do local x = 1 end", None, "congela"),
    ("bucle con task.wait", "while true do task.wait(1) end", None, None),
    ("wait obsoleto", "wait(1)", None, "task.wait"),
    ("task.wait no avisa", "task.wait(1)", None, None),
    ("loadstring sin pcall", 'loadstring(game:HttpGet("u"))()', None, "pcall"),
    ("loadstring con pcall", 'pcall(function() loadstring(game:HttpGet("u"))() end)', None, None),
    ("if-expresion Luau", "local a = if x then 1 else 2", None, None),
    ("if-expresion con else if", "local a = if x then 1 else if y then 2 else 3", None, None),
    ("if-expresion en return", "local function f() return if x then 1 else 2 end", None, None),
    ("repeat-until", "repeat local x = 1 until x", None, None),
    ("elseif y else", "if a then b() elseif c then d() else e() end", None, None),
    ("Luau: += y backticks", "local x = 1\nx += 1\nlocal s = `valor {x}`", None, None),
    ("Luau: tipos y continue", "local a: number = 1\nfor i = 1, 3 do if i == 2 then continue end end", None, None),
    ("tabla con funcion", "local t = {a = function() return 1 end, b = 2}", None, None),
    ("cadena larga y comentario", "local s = [[ end end ]]\n--[[ if if ]]\nlocal y = 1", None, None),
    ("do suelto", "do local a = 1 end", None, None),
    ("for dentro de funcion", "local function f() for i = 1, 3 do print(i) end end", None, None),
    ("while con condicion", "while x < 3 do x += 1 end", None, None),
]


def selftest():
    bad = 0
    for name, code, want_err, want_warn in SELFTEST:
        errs, warns = check_source(code)
        ok = True
        if want_err is None and errs:
            ok = False
        if want_err is not None and not any(want_err in m for _, m in errs):
            ok = False
        if want_warn is None and warns:
            ok = False
        if want_warn is not None and not any(want_warn in m for _, m in warns):
            ok = False
        if not ok:
            bad += 1
            print("FALLA  %-28s errs=%s warns=%s" % (name, errs, warns))
        else:
            print("ok     %s" % name)
    print("\n%d de %d pruebas correctas" % (len(SELFTEST) - bad, len(SELFTEST)))
    return 1 if bad else 0


def main(argv):
    if "--selftest" in argv:
        return selftest()
    strict = "--strict" in argv
    files = [a for a in argv if not a.startswith("--")]
    if not files:
        print(__doc__)
        return 2
    code = 0
    for path in files:
        code |= check_file(path, strict)
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
