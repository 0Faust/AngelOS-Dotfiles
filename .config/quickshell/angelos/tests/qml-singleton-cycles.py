#!/usr/bin/env python3
"""Static detector for QML singleton creation cycles (config/ and services/).

In Qt/Quickshell, `Connections { target: X }` and `Binding { target: X }` inside
a `pragma Singleton` evaluate `target` synchronously during `QQmlComponent::create()`.
Any cycle in `target:` dependencies (or a low-level core singleton like `Shell`
referencing high-level UI services such as `DeskMenu`) triggers:
  QQmlComponent: Component creation is recursing - aborting
which silently breaks unrelated services (e.g. WorkspaceAnim / ctl.sock / Alt+Tab).
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent

COMMENT_OR_STR = re.compile(
    r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'',
    re.S,
)
TARGET_REF = re.compile(r"\btarget\s*:\s*([A-Z][A-Za-z0-9_]*)\b")
IDENT_REF = re.compile(r"\b([A-Z][A-Za-z0-9_]*)\s*\.")

# High-level UI/action singletons that core `Shell.qml` must never reference.
SHELL_FORBIDDEN = {
    "BarLayout",
    "DeskMenu",
    "PaletteGenerator",
    "StartApps",
    "WallPicker",
}


def strip_comments_and_strings(text: str) -> str:
    return COMMENT_OR_STR.sub(" ", text)


def find_sccs(adj: dict[str, set[str]]) -> list[list[str]]:
    index = 0
    stack: list[str] = []
    on_stack: set[str] = set()
    indices: dict[str, int] = {}
    lowlink: dict[str, int] = {}
    out: list[list[str]] = []

    def strong(v: str) -> None:
        nonlocal index
        indices[v] = lowlink[v] = index
        index += 1
        stack.append(v)
        on_stack.add(v)
        for w in sorted(adj[v]):
            if w not in indices:
                strong(w)
                lowlink[v] = min(lowlink[v], lowlink[w])
            elif w in on_stack:
                lowlink[v] = min(lowlink[v], indices[w])
        if lowlink[v] == indices[v]:
            comp = []
            while True:
                w = stack.pop()
                on_stack.remove(w)
                comp.append(w)
                if w == v:
                    break
            if len(comp) > 1:
                out.append(sorted(comp))

    for v in sorted(adj):
        if v not in indices:
            strong(v)
    return out


def main() -> int:
    singletons: dict[str, str] = {}
    for folder in ("config", "services"):
        for path in sorted((ROOT / folder).glob("*.qml")):
            txt = path.read_text(errors="ignore")
            if re.search(r"^\s*pragma\s+Singleton\b", txt, re.M):
                singletons[path.stem] = txt

    names = set(singletons)
    adj: dict[str, set[str]] = {name: set() for name in singletons}
    errors: list[str] = []

    for name, txt in singletons.items():
        clean = strip_comments_and_strings(txt)
        for m in TARGET_REF.finditer(clean):
            target = m.group(1)
            if target in names and target != name:
                adj[name].add(target)

    if "Shell" in singletons:
        shell_clean = strip_comments_and_strings(singletons["Shell"])
        shell_refs = {m.group(1) for m in IDENT_REF.finditer(shell_clean)}
        bad = sorted(shell_refs & SHELL_FORBIDDEN)
        if bad:
            errors.append(
                f"Shell.qml references forbidden high-level singleton(s): {', '.join(bad)}"
            )

    cycles = find_sccs(adj)
    for comp in cycles:
        lines = ["cycle: " + " <-> ".join(comp)]
        for u in comp:
            edges = sorted(adj[u] & set(comp))
            if edges:
                lines.append(f"  {u} -> {', '.join(edges)}")
        errors.append("\n".join(lines))

    if errors:
        print("FAIL: QML singleton cycle check failed:")
        for err in errors:
            print(err)
        return 1

    edge_count = sum(len(v) for v in adj.values())
    print(f"OK: {len(singletons)} QML singletons ({edge_count} target edges), 0 cycles")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
