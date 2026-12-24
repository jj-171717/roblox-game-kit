"""Fails when a function body has more than 15 lines of code (blank and comment lines not counted).
Usage: python3 -I tools/fnlen.py <files or folders>.  shortcut: matches `end` by indentation, so it needs tabbed code."""
import ast, pathlib, re, sys

LIMIT = 15
OPENS = re.compile(r"\bfunction\b[^()]*\(")


def luau(text):
    lines = text.split("\n")
    for start, line in enumerate(lines):
        if line.strip().startswith("--") or not OPENS.search(line) or re.search(r"\bend\b[\s),}]*$", line):
            continue
        if "->" in line and "function" not in line.split("->")[0]:
            continue
        indent = line[: len(line) - len(line.lstrip("\t"))]
        end = next((i for i in range(start + 1, len(lines)) if re.match(indent + r"end\b", lines[i])), None)
        if end is not None:
            yield start + 1, code(lines[start + 1 : end], "--")


def python(text):
    lines = text.split("\n")
    for node in ast.walk(ast.parse(text)):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            yield node.lineno, code(lines[node.body[0].lineno - 1 : node.end_lineno], "#")


def code(body, comment):
    return sum(1 for line in body if line.strip() and not line.strip().startswith(comment))


def files(paths):
    for path in map(pathlib.Path, paths):
        yield from (sorted(path.rglob("*")) if path.is_dir() else [path])


def long_functions(paths):
    for path in files(paths):
        reader = {".luau": luau, ".py": python}.get(path.suffix)
        for line, length in reader(path.read_text()) if reader else []:
            if length > LIMIT:
                yield f"{path}:{line} has {length} lines"


assert list(luau("local function f()\n" + "\tx()\n" * 16 + "end"))[0][1] == 16
found = list(long_functions(sys.argv[1:]))
print("\n".join(found) or "all functions are 15 lines or less")
sys.exit(1 if found else 0)
