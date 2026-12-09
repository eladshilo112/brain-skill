#!/usr/bin/env python3
"""Generate both native forms of the brain skill from the single protocol source.

Usage:
    python scripts/build.py          write the generated files
    python scripts/build.py --check  write nothing; exit 1 if any generated file drifted

Standard library only. Output is UTF-8 without BOM, LF line endings, deterministic.
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
MARKER = "<!-- PROTOCOL -->"
TOOLS = ("claude", "codex")


def _read(path: Path) -> str:
    data = path.read_bytes()
    if data.startswith(b"\xef\xbb\xbf"):
        data = data[3:]
    return data.decode("utf-8").replace("\r\n", "\n").replace("\r", "\n")


def _ensure_final_newline(text: str) -> str:
    return text if text.endswith("\n") else text + "\n"


def render_skill(tool: str) -> str:
    head_path = SRC / f"{tool}.head.md"
    head = _read(head_path)
    protocol = _read(SRC / "protocol.md").rstrip("\n")
    lines = head.split("\n")
    hits = [i for i, line in enumerate(lines) if line.strip() == MARKER]
    if len(hits) != 1:
        raise SystemExit(
            f"build: {head_path.relative_to(ROOT).as_posix()} must contain the line "
            f"'{MARKER}' exactly once (found {len(hits)})"
        )
    lines[hits[0]] = protocol
    return _ensure_final_newline("\n".join(lines))


def expected_outputs() -> dict[str, bytes]:
    """Map repo-relative POSIX path -> exact bytes the build produces."""
    out: dict[str, str] = {}
    refs = sorted((SRC / "references").glob("*.md"))
    if not refs:
        raise SystemExit("build: no files in src/references/")
    assets = sorted((SRC / "assets").glob("*.md"))
    local_example = _read(SRC / "LOCAL.example.md")
    for tool in TOOLS:
        base = f"{tool}/skills/brain"
        out[f"{base}/SKILL.md"] = render_skill(tool)
        for ref in refs:
            out[f"{base}/references/{ref.name}"] = _ensure_final_newline(_read(ref))
        for asset in assets:
            out[f"{base}/assets/{asset.name}"] = _ensure_final_newline(_read(asset))
        out[f"{base}/LOCAL.example.md"] = _ensure_final_newline(local_example)
    out["codex/skills/brain/agents/openai.yaml"] = _ensure_final_newline(_read(SRC / "openai.yaml"))
    return {path: text.encode("utf-8") for path, text in sorted(out.items())}


MANAGED_DIRS = ("references", "assets")


def drift() -> list[str]:
    """Return a list of human-readable drift problems (empty when in sync)."""
    problems = []
    expected = expected_outputs()
    for rel, data in expected.items():
        target = ROOT / rel
        if not target.is_file():
            problems.append(f"missing: {rel}")
        elif target.read_bytes() != data:
            problems.append(f"differs: {rel}")
    for tool in TOOLS:
        for sub in MANAGED_DIRS:
            folder = ROOT / tool / "skills" / "brain" / sub
            if folder.is_dir():
                for p in sorted(folder.glob("*.md")):
                    rel = p.relative_to(ROOT).as_posix()
                    if rel not in expected:
                        problems.append(f"extra: {rel} (no source in src/{sub}/)")
    return problems


def build() -> int:
    written = 0
    for rel, data in expected_outputs().items():
        target = ROOT / rel
        if target.is_file() and target.read_bytes() == data:
            print(f"unchanged {rel}")
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        written += 1
        print(f"wrote     {rel}")
    print(f"build: done, {written} file(s) written")
    return 0


def check() -> int:
    problems = drift()
    if problems:
        for p in problems:
            print(f"drift: {p}")
        print("build --check: FAILED. Generated files are out of date; run `python scripts/build.py` "
              "and never edit generated files by hand.")
        return 1
    print("build --check: OK, generated files match the sources")
    return 0


def main(argv: list[str]) -> int:
    args = argv[1:]
    if args == ["--check"]:
        return check()
    if not args:
        return build()
    print("usage: python scripts/build.py [--check]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
