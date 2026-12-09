#!/usr/bin/env python3
"""Validate the brain skill repository. Standard library only.

Prints one PASS/FAIL line per check and exits 0 only when every check passes.
"""
from __future__ import annotations

import json
import re
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True  # keep the repo free of __pycache__
sys.path.insert(0, str(ROOT / "scripts"))
import build  # noqa: E402

TOOLS = ("claude", "codex")
AGENTS = ("brain-scout", "brain-builder", "brain-checker")
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
SPEC_KEYS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
CLAUDE_EXTRA_KEYS = {"argument-hint", "model", "effort", "disable-model-invocation"}
# Generic patterns for private paths. Add your own private words (names,
# companies, folders), one per line, to a file named .private-terms in the
# repo root. That file is git-ignored, so the words themselves never ship.
PERSONAL_PATTERNS = [
    re.compile(r"[A-Za-z]:[\\/]+Users[\\/]+[^\\/<>\s]+", re.IGNORECASE),
    re.compile(r"/(Users|home)/[a-z0-9._-]+/", re.IGNORECASE),
]
_terms = ROOT / ".private-terms"
if _terms.is_file():
    for _line in _terms.read_text(encoding="utf-8").splitlines():
        _line = _line.strip()
        if _line and not _line.startswith("#"):
            PERSONAL_PATTERNS.append(re.compile(re.escape(_line), re.IGNORECASE))
SKIP_DIRS = {".git", "__pycache__", ".venv", "node_modules"}


def rel(p: Path) -> str:
    return p.relative_to(ROOT).as_posix()


def repo_files(base: Path | None = None):
    base = base or ROOT
    for p in sorted(base.rglob("*")):
        if p.is_file() and not any(part in SKIP_DIRS for part in p.relative_to(ROOT).parts):
            yield p


def read_text(p: Path) -> str:
    return p.read_bytes().decode("utf-8")


def frontmatter(p: Path) -> dict:
    """Parse the simple YAML frontmatter used here: top-level `key: value` lines,
    indented lines belong to the previous key (nested mapping, kept as raw text)."""
    lines = read_text(p).split("\n")
    if not lines or lines[0].strip() != "---":
        raise ValueError(f"{rel(p)}: no frontmatter opening '---'")
    try:
        end = lines.index("---", 1)
    except ValueError as exc:
        raise ValueError(f"{rel(p)}: no frontmatter closing '---'") from exc
    data: dict = {}
    current = None
    for line in lines[1:end]:
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if line[0] in " \t":
            if current is None:
                raise ValueError(f"{rel(p)}: indented line before any key: {line!r}")
            data[current] = (data[current] + "\n" + line.strip()).strip()
            continue
        if ":" not in line:
            raise ValueError(f"{rel(p)}: cannot parse frontmatter line: {line!r}")
        key, _, value = line.partition(":")
        key, value = key.strip(), value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
            value = value[1:-1]
        if key in data:
            raise ValueError(f"{rel(p)}: duplicate key {key!r}")
        data[key] = value
        current = key
    return data


def skill_paths():
    return {tool: ROOT / tool / "skills" / "brain" / "SKILL.md" for tool in TOOLS}


# ---- checks: each returns a list of problems ------------------------------------

def check_a_no_drift():
    return build.drift()


def check_b_skill_basics():
    problems = []
    for tool, p in skill_paths().items():
        if not p.is_file():
            problems.append(f"{rel(p)} missing")
            continue
        fm = frontmatter(p)
        name, desc = fm.get("name", ""), fm.get("description", "")
        if not name:
            problems.append(f"{rel(p)}: no name")
        if not desc:
            problems.append(f"{rel(p)}: no description")
        if name != p.parent.name or name != "brain":
            problems.append(f"{rel(p)}: name {name!r} must equal folder {p.parent.name!r} and 'brain'")
        if not NAME_RE.match(name) or not 1 <= len(name) <= 64:
            problems.append(f"{rel(p)}: name {name!r} breaks the naming rule")
        if not 1 <= len(desc) <= 1024:
            problems.append(f"{rel(p)}: description length {len(desc)} not in 1..1024")
        n_lines = read_text(p).count("\n")
        if n_lines >= 500:
            problems.append(f"{rel(p)}: {n_lines} lines, must be under 500")
    return problems


def check_c_frontmatter_keys():
    problems = []
    for tool, p in skill_paths().items():
        allowed = SPEC_KEYS | (CLAUDE_EXTRA_KEYS if tool == "claude" else set())
        extra = sorted(set(frontmatter(p)) - allowed)
        if extra:
            problems.append(f"{rel(p)}: keys not allowed: {', '.join(extra)}")
    return problems


SHIPPED_DIRS = ("references", "assets")


def check_d_references():
    """references/ and assets/: the shipped set and bytes equal src/, and every
    mention of references/<name>.md or assets/<name>.md resolves to a shipped file."""
    problems = []
    mention_re = re.compile(r"(?<![A-Za-z0-9_-])(references|assets)/([A-Za-z0-9._-]+\.md)")
    src_sets = {
        sub: {p.name: p.read_bytes() for p in (ROOT / "src" / sub).glob("*.md")} for sub in SHIPPED_DIRS
    }
    for tool in TOOLS:
        skill_dir = ROOT / tool / "skills" / "brain"
        docs = [skill_dir / "SKILL.md"]
        for sub in SHIPPED_DIRS:
            docs += sorted((skill_dir / sub).glob("*.md"))
        for doc in docs:
            for sub, name in sorted(set(mention_re.findall(read_text(doc)))):
                if not (skill_dir / sub / name).is_file():
                    problems.append(f"{rel(doc)} mentions {sub}/{name}, missing in {rel(skill_dir)}")
        for sub in SHIPPED_DIRS:
            src_files = src_sets[sub]
            shipped = {p.name: p.read_bytes() for p in (skill_dir / sub).glob("*.md")}
            if set(shipped) != set(src_files):
                problems.append(f"{tool}: {sub} set {sorted(shipped)} != src {sorted(src_files)}")
            for name, data in src_files.items():
                if name in shipped and shipped[name] != data:
                    problems.append(f"{tool}/skills/brain/{sub}/{name} differs from src/{sub}/{name}")
    return problems


def check_e_agents():
    problems = []
    for p in sorted((ROOT / "claude" / "agents").glob("*.md")):
        try:
            fm = frontmatter(p)
        except ValueError as exc:
            problems.append(str(exc))
            continue
        if not fm.get("name") or not fm.get("description"):
            problems.append(f"{rel(p)}: needs name and description")
        if fm.get("name") != p.stem:
            problems.append(f"{rel(p)}: name {fm.get('name')!r} != file stem {p.stem!r}")
    for p in sorted((ROOT / "codex" / "agents").glob("*.toml")):
        try:
            data = tomllib.loads(read_text(p))
        except tomllib.TOMLDecodeError as exc:
            problems.append(f"{rel(p)}: TOML error: {exc}")
            continue
        for key in ("name", "description", "developer_instructions"):
            if not data.get(key):
                problems.append(f"{rel(p)}: missing {key}")
        if data.get("name") != p.stem:
            problems.append(f"{rel(p)}: name {data.get('name')!r} != file stem {p.stem!r}")
    return problems


def check_f_agent_names():
    problems = []
    mentioned = set()
    for head in ("claude.head.md", "codex.head.md"):
        mentioned |= set(re.findall(r"brain-(?:scout|builder|checker)", read_text(ROOT / "src" / head)))
    if mentioned != set(AGENTS):
        problems.append(f"head files mention {sorted(mentioned)}, expected {sorted(AGENTS)}")
    for name in sorted(mentioned):
        for path in (ROOT / "claude" / "agents" / f"{name}.md", ROOT / "codex" / "agents" / f"{name}.toml"):
            if not path.is_file():
                problems.append(f"agent {name} missing: {rel(path)}")
    return problems


PERSONAL_SCAN_DIRS = ("claude", "codex", "src", "tests")
PERSONAL_SCAN_FILES = ("README.md", "README.he.md", "CHANGELOG.md", "SECURITY.md", "AGENTS.md", "CLAUDE.md")
# The address of this repository is public by definition; it is the only link allowed
# outside LICENSE, and its account name is not treated as personal data.
OWN_REPO = "eladshilo112/brain-skill"
OWN_ACCOUNT = OWN_REPO.split("/")[0]
OWN_URL_PREFIX = "https:" + "//github.com/" + OWN_REPO
URL_RE = re.compile(r"https?://[^\s`\"'<>)\]]*", re.IGNORECASE)
URL_EXEMPT = {"LICENSE"}


def check_g_personal_data():
    problems = []
    files = [p for top in PERSONAL_SCAN_DIRS if (ROOT / top).is_dir() for p in repo_files(ROOT / top)]
    for name in PERSONAL_SCAN_FILES:
        if (ROOT / name).is_file():
            files.append(ROOT / name)
        else:
            problems.append(f"{name} missing")
    for p in files:
        if p.name == "LICENSE":
            continue
        try:
            text = read_text(p)
        except UnicodeDecodeError:
            problems.append(f"{rel(p)}: not UTF-8 text")
            continue
        for n, line in enumerate(text.split("\n"), 1):
            line = line.replace(OWN_ACCOUNT, "")
            for pat in PERSONAL_PATTERNS:
                if pat.search(line):
                    problems.append(f"{rel(p)}:{n}: matches {pat.pattern!r}")
    return problems


def check_h_manifests():
    problems = []
    parsed = {}
    for p in repo_files():
        if p.suffix == ".json":
            try:
                parsed[rel(p)] = json.loads(read_text(p))
            except (json.JSONDecodeError, UnicodeDecodeError) as exc:
                problems.append(f"{rel(p)}: {exc}")
    plugin = parsed.get("claude/.claude-plugin/plugin.json")
    if plugin is None:
        problems.append("claude/.claude-plugin/plugin.json missing or invalid")
    elif plugin.get("name") != "brain":
        problems.append("plugin.json name must be 'brain'")
    market = parsed.get(".claude-plugin/marketplace.json")
    if market is None:
        problems.append(".claude-plugin/marketplace.json missing or invalid")
    else:
        if not market.get("name"):
            problems.append("marketplace.json: no name")
        if not (market.get("owner") or {}).get("name"):
            problems.append("marketplace.json: no owner.name")
        entries = market.get("plugins") or []
        if not any(e.get("name") == "brain" and e.get("source") == "./claude" for e in entries):
            problems.append("marketplace.json: no plugins entry {name: brain, source: ./claude}")
    return problems


def check_i_no_local_md():
    return [f"{rel(p)} must not exist in the repo" for p in repo_files() if p.name == "LOCAL.md"]


def check_j_no_urls():
    problems = []
    for p in repo_files():
        if rel(p) in URL_EXEMPT:
            continue
        try:
            text = read_text(p)
        except UnicodeDecodeError:
            continue
        for n, line in enumerate(text.split("\n"), 1):
            for url in URL_RE.findall(line):
                if url != OWN_URL_PREFIX and not url.startswith((OWN_URL_PREFIX + ".git", OWN_URL_PREFIX + "/")):
                    problems.append(f"{rel(p)}:{n}: external URL")
    return problems


def _head_version(path: Path) -> str | None:
    meta = frontmatter(path).get("metadata", "")
    m = re.search(r"(?m)^version:\s*[\"']?([^\"'\s]+)[\"']?\s*$", meta)
    return m.group(1) if m else None


def _line_version(path: Path, pattern: str) -> str | None:
    m = re.search(pattern, read_text(path))
    return m.group(1) if m else None


def check_k_one_version():
    sources = {}
    for head in ("claude.head.md", "codex.head.md"):
        sources[f"src/{head} metadata.version"] = _head_version(ROOT / "src" / head)
    plugin = json.loads(read_text(ROOT / "claude" / ".claude-plugin" / "plugin.json"))
    sources["claude/.claude-plugin/plugin.json version"] = plugin.get("version")
    sources["README.md 'Version X.'"] = _line_version(ROOT / "README.md", r"(?m)^Version (\S+?)\.(?:\s|$)")
    sources["README.he.md version line"] = _line_version(ROOT / "README.he.md", r"(?m)^גרסה (\S+?)\.(?:\s|$)")
    sources["CHANGELOG.md first '## X'"] = _line_version(ROOT / "CHANGELOG.md", r"(?m)^## (\S+)")
    problems = [f"{where}: not found" for where, v in sources.items() if not v]
    found = {v for v in sources.values() if v}
    if len(found) > 1:
        problems.append("versions differ: " + "; ".join(f"{w} = {v}" for w, v in sources.items() if v))
    return problems


COUNT_DOCS = ("README.md", "README.he.md", "AGENTS.md")
COUNT_RE = re.compile(r"(?<![\d.])(\d+) (files|unchanged|new|קבצים)(?![A-Za-z֐-׿])")


def installed_file_count() -> int:
    """Files the installers copy: both skill folders plus the brain-* agent files."""
    n = 0
    for tool, agent_glob in (("claude", "brain-*.md"), ("codex", "brain-*.toml")):
        n += sum(1 for p in (ROOT / tool / "skills" / "brain").rglob("*") if p.is_file())
        n += sum(1 for p in (ROOT / tool / "agents").glob(agent_glob) if p.is_file())
    return n


def check_l_file_counts():
    problems = []
    n = installed_file_count()
    for name in COUNT_DOCS:
        p = ROOT / name
        if not p.is_file():
            problems.append(f"{name} missing")
            continue
        for line_no, line in enumerate(read_text(p).split("\n"), 1):
            for num, word in COUNT_RE.findall(line):
                if word == "new" and num == "0":
                    continue
                if int(num) != n:
                    problems.append(f"{name}:{line_no}: '{num} {word}' but the installers copy {n} files")
    return problems


CHECKS = [
    ("a", "generated files match the sources (no drift)", check_a_no_drift),
    ("b", "SKILL.md name, description and length", check_b_skill_basics),
    ("c", "SKILL.md frontmatter keys allowed per tool", check_c_frontmatter_keys),
    ("d", "references and assets exist and match src/references and src/assets", check_d_references),
    ("e", "agent files well formed", check_e_agents),
    ("f", "agents named in the head files exist for both tools", check_f_agent_names),
    ("g", "no personal data in shipped files and docs", check_g_personal_data),
    ("h", "JSON manifests", check_h_manifests),
    ("i", "no LOCAL.md in the repo", check_i_no_local_md),
    ("j", "no link outside this repository, except in LICENSE", check_j_no_urls),
    ("k", "one version everywhere", check_k_one_version),
    ("l", "stated file counts match what the installers copy", check_l_file_counts),
]


def main() -> int:
    failed = 0
    for letter, title, fn in CHECKS:
        try:
            problems = fn()
        except (ValueError, OSError, SystemExit) as exc:
            problems = [f"error: {exc}"]
        if problems:
            failed += 1
            print(f"FAIL {letter}. {title}")
            for p in problems:
                print(f"     - {p}")
        else:
            print(f"PASS {letter}. {title}")
    print(f"validate: {len(CHECKS) - failed}/{len(CHECKS)} checks passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
