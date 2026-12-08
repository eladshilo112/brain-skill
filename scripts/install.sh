#!/usr/bin/env bash
# Install the brain skill and its subagents for Claude Code, Codex, or both.
# macOS (bash 3.2 or later), Linux and Git Bash on Windows.
#
# Usage: scripts/install.sh [--tool claude|codex|both] [--brain-model inherit]
#                           [--claude-home DIR] [--agents-home DIR] [--codex-home DIR] [--dry-run]
#
# Before replacing an existing file that differs, the old file is copied byte-exact to
# <home>/backups/brain-<yyyyMMdd-HHmmss>/<same relative path>; that folder is always new
# (a numeric suffix is added if the name exists). A file named LOCAL.md is never created,
# overwritten or deleted. Nothing is ever deleted. Each file is written to a temporary file
# in the same folder and then renamed over the destination. The target folders themselves
# may be junctions or symlinked folders; a destination file that is a link, any link below
# a target skill folder, or a link in the backups folder stops the run before any write.
# --dry-run creates nothing at all, temporary files included.
set -euo pipefail

TOOL="both"
BRAIN_MODEL="inherit"
CLAUDE_HOME_DIR="${HOME}/.claude"
AGENTS_HOME_DIR="${HOME}/.agents"
CODEX_HOME_DIR="${HOME}/.codex"
DRY_RUN=0
CUR_TMP=""

die() { echo "ERROR: $*" >&2; exit 1; }
need_value() { [ "$#" -ge 2 ] && [ -n "$2" ] || die "option $1 needs a value"; }
cleanup() { if [ -n "$CUR_TMP" ] && [ -f "$CUR_TMP" ] && [ ! -L "$CUR_TMP" ]; then rm -f "$CUR_TMP"; fi; }
trap cleanup EXIT

while [ "$#" -gt 0 ]; do
  case "$1" in
    --tool) need_value "$@"; TOOL="$2"; shift 2 ;;
    --brain-model) need_value "$@"; BRAIN_MODEL="$2"; shift 2 ;;
    --claude-home) need_value "$@"; CLAUDE_HOME_DIR="$2"; shift 2 ;;
    --agents-home) need_value "$@"; AGENTS_HOME_DIR="$2"; shift 2 ;;
    --codex-home) need_value "$@"; CODEX_HOME_DIR="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

case "$TOOL" in claude|codex|both) ;; *) die "--tool must be claude, codex or both" ;; esac

# Whole-string check (not line by line). Characters are listed explicitly so that no
# locale can widen a range; any newline, space or other character is rejected.
ALNUM='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
case "$BRAIN_MODEL" in
  "") die "invalid --brain-model: empty" ;;
esac
case "$BRAIN_MODEL" in
  [!$ALNUM]*) die "invalid --brain-model: $BRAIN_MODEL" ;;
esac
case "$BRAIN_MODEL" in
  *[!]$ALNUM._[-]*) die "invalid --brain-model: $BRAIN_MODEL" ;;
esac

REPO="$(cd "$(dirname "$0")/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
FILE_MODE="$(printf '%o' $(( 0666 & ~0$(umask) )))"
N_NEW=0; N_REPLACED=0; N_UNCHANGED=0; N_BACKED_UP=0; N_SKIPPED=0

strip_trailing_slash() { local p="$1"; while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p="${p%/}"; done; printf '%s' "$p"; }
CLAUDE_HOME_DIR="$(strip_trailing_slash "$CLAUDE_HOME_DIR")"
AGENTS_HOME_DIR="$(strip_trailing_slash "$AGENTS_HOME_DIR")"
CODEX_HOME_DIR="$(strip_trailing_slash "$CODEX_HOME_DIR")"

# Rewrite only the first model: line inside the frontmatter; output to stdout.
render_model() {
  awk -v m="$1" '
    NR == 1 { print; infm = ($0 == "---"); next }
    infm && $0 == "---" { infm = 0; print; next }
    infm && !done && /^model:/ { print "model: " m; done = 1; next }
    { print }
    END { if (!done) exit 3 }
  ' "$2"
}

# The plan: parallel arrays, one entry per file (bash 3.2 has no associative arrays).
P_SRC=(); P_DEST=(); P_HOME=(); P_MODEL=(); P_SKIP=()
SKILL_DIRS=(); HOME_DIRS=()

plan_file() {
  local src="$1" dest="$2" home="$3" model="${4:-}"
  local i=${#P_SRC[@]}
  P_SRC[$i]="$src"; P_DEST[$i]="$dest"; P_HOME[$i]="$home"; P_MODEL[$i]="$model"; P_SKIP[$i]=0
  if [ "$(basename "$dest")" = "LOCAL.md" ]; then P_SKIP[$i]=1; return 0; fi
  [ "${dest#"$home"/}" != "$dest" ] || die "$dest is not inside $home"
  if [ -n "$model" ]; then
    render_model "$model" "$src" > /dev/null || die "no model line in the frontmatter of $src"
  fi
}

plan_tree() {
  local srcdir="$1" destdir="$2" home="$3" model="${4:-}" f rel m
  [ -d "$srcdir" ] || die "source folder missing: $srcdir"
  while IFS= read -r f; do
    rel="${f#"$srcdir"/}"
    m=""; [ "$rel" = "SKILL.md" ] && m="$model"
    plan_file "$f" "$destdir/$rel" "$home" "$m"
  done < <(find "$srcdir" -type f | LC_ALL=C sort)
}

plan_agents() {
  local srcdir="$1" pattern="$2" destdir="$3" home="$4" f found=0
  for f in "$srcdir"/$pattern; do
    [ -f "$f" ] || continue
    found=1
    plan_file "$f" "$destdir/$(basename "$f")" "$home"
  done
  [ "$found" -eq 1 ] || die "no agent files matching $pattern in $srcdir"
}

# Read-only checks over every planned copy; stops before the first write.
PROBLEMS=0
problem() { echo "unsafe    $*" >&2; PROBLEMS=$((PROBLEMS + 1)); }

preflight() {
  local i d h bk l dest
  for d in "${SKILL_DIRS[@]}"; do
    if [ -e "$d" ] || [ -L "$d" ]; then
      if [ ! -d "$d" ]; then problem "target skill folder is not a folder: $d"; continue; fi
      # -H follows the top folder itself (it may be a link) but no link below it.
      while IFS= read -r l; do
        problem "link found below the target skill folder: $l"
      done < <(find -H "$d" -type l -print)
    fi
  done
  i=0
  while [ "$i" -lt "${#P_DEST[@]}" ]; do
    dest="${P_DEST[$i]}"
    if [ "${P_SKIP[$i]}" -eq 0 ]; then
      if [ -L "$dest" ]; then problem "destination file is a link: $dest"
      elif [ -e "$dest" ] && [ ! -f "$dest" ]; then problem "destination is not a regular file: $dest"
      fi
    fi
    i=$((i + 1))
  done
  for h in "${HOME_DIRS[@]}"; do
    bk="$h/backups"
    if [ -L "$bk" ]; then problem "backups folder is a link: $bk"; continue; fi
    [ -e "$bk" ] || continue
    if [ ! -d "$bk" ]; then problem "backups is not a folder: $bk"; continue; fi
    while IFS= read -r l; do
      problem "link found inside the backups folder: $l"
    done < <(find "$bk" -type l -print)
  done
  [ "$PROBLEMS" -eq 0 ] || die "stopped before writing anything: $PROBLEMS unsafe path(s). Remove or replace the links listed above, then run again."
}

# Backup folder per home, created exclusively with mkdir (fails if it exists).
BK_HOMES=(); BK_ROOTS=()
BACKUP_ROOT=""
backup_root() {
  local home="$1" i=0 bk cand n=0
  while [ "$i" -lt "${#BK_HOMES[@]}" ]; do
    if [ "${BK_HOMES[$i]}" = "$home" ]; then BACKUP_ROOT="${BK_ROOTS[$i]}"; return 0; fi
    i=$((i + 1))
  done
  bk="$home/backups"
  [ ! -L "$bk" ] || die "backups folder is a link: $bk"
  mkdir -p "$bk"
  while [ "$n" -lt 1000 ]; do
    cand="$bk/brain-$STAMP"; [ "$n" -gt 0 ] && cand="$cand-$n"
    if [ ! -e "$cand" ] && [ ! -L "$cand" ] && mkdir "$cand" 2>/dev/null; then
      BK_HOMES[${#BK_HOMES[@]}]="$home"; BK_ROOTS[${#BK_ROOTS[@]}]="$cand"
      BACKUP_ROOT="$cand"; return 0
    fi
    [ -e "$cand" ] || [ -L "$cand" ] || die "cannot create backup folder $cand"
    n=$((n + 1))
  done
  die "could not create a new backup folder under $bk"
}

# write_atomic SRC DEST MODEL: temp file in the destination folder, then rename over it.
write_atomic() {
  local src="$1" dest="$2" model="$3" dir
  dir="$(dirname "$dest")"
  mkdir -p "$dir"
  CUR_TMP="$(mktemp "$dir/.$(basename "$dest").brain-tmp.XXXXXX")" || die "cannot create a temporary file in $dir"
  if [ -n "$model" ]; then
    render_model "$model" "$src" > "$CUR_TMP" || die "cannot write $dest"
  else
    cat "$src" > "$CUR_TMP" || die "cannot write $dest"
  fi
  chmod "$FILE_MODE" "$CUR_TMP" || die "cannot set permissions on $CUR_TMP"
  [ ! -L "$dest" ] || die "destination file became a link: $dest"
  mv -f "$CUR_TMP" "$dest" || die "cannot replace $dest"
  CUR_TMP=""
}

same_content() {
  local src="$1" dest="$2" model="$3"
  if [ -n "$model" ]; then
    render_model "$model" "$src" | cmp -s - "$dest"
  else
    cmp -s "$src" "$dest"
  fi
}

run_file() {
  local i="$1" src dest home model relpath backup
  src="${P_SRC[$i]}"; dest="${P_DEST[$i]}"; home="${P_HOME[$i]}"; model="${P_MODEL[$i]}"
  if [ "${P_SKIP[$i]}" -eq 1 ]; then
    echo "skip      $dest (LOCAL.md is never written by the installer)"
    N_SKIPPED=$((N_SKIPPED + 1)); return 0
  fi
  if [ -f "$dest" ]; then
    if same_content "$src" "$dest" "$model"; then
      echo "unchanged $dest"; N_UNCHANGED=$((N_UNCHANGED + 1)); return 0
    fi
    relpath="${dest#"$home"/}"
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "would back up $dest -> $home/backups/brain-$STAMP/$relpath (or a new numbered folder if that one exists)"
      echo "would replace $dest"
    else
      backup_root "$home"
      backup="$BACKUP_ROOT/$relpath"
      mkdir -p "$(dirname "$backup")"
      ( set -C; cat "$dest" > "$backup" ) || die "cannot write backup $backup"
      echo "backup    $dest -> $backup"
      write_atomic "$src" "$dest" "$model"
      echo "replace   $dest"
    fi
    N_BACKED_UP=$((N_BACKED_UP + 1)); N_REPLACED=$((N_REPLACED + 1)); return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "would install $dest"
  else
    write_atomic "$src" "$dest" "$model"
    echo "install   $dest"
  fi
  N_NEW=$((N_NEW + 1))
}

if [ "$DRY_RUN" -eq 1 ]; then echo "Dry run: nothing will be written."; fi
echo "Repository: $REPO"
if [ "$TOOL" = "claude" ] || [ "$TOOL" = "both" ]; then
  echo "Claude Code -> $CLAUDE_HOME_DIR (brain model: $BRAIN_MODEL)"
  plan_tree "$REPO/claude/skills/brain" "$CLAUDE_HOME_DIR/skills/brain" "$CLAUDE_HOME_DIR" "$BRAIN_MODEL"
  plan_agents "$REPO/claude/agents" "brain-*.md" "$CLAUDE_HOME_DIR/agents" "$CLAUDE_HOME_DIR"
  SKILL_DIRS[${#SKILL_DIRS[@]}]="$CLAUDE_HOME_DIR/skills/brain"
  HOME_DIRS[${#HOME_DIRS[@]}]="$CLAUDE_HOME_DIR"
fi
if [ "$TOOL" = "codex" ] || [ "$TOOL" = "both" ]; then
  echo "Codex skill -> $AGENTS_HOME_DIR ; Codex agents -> $CODEX_HOME_DIR"
  plan_tree "$REPO/codex/skills/brain" "$AGENTS_HOME_DIR/skills/brain" "$AGENTS_HOME_DIR"
  plan_agents "$REPO/codex/agents" "brain-*.toml" "$CODEX_HOME_DIR/agents" "$CODEX_HOME_DIR"
  SKILL_DIRS[${#SKILL_DIRS[@]}]="$AGENTS_HOME_DIR/skills/brain"
  HOME_DIRS[${#HOME_DIRS[@]}]="$AGENTS_HOME_DIR"
  HOME_DIRS[${#HOME_DIRS[@]}]="$CODEX_HOME_DIR"
fi

preflight
i=0
while [ "$i" -lt "${#P_DEST[@]}" ]; do run_file "$i"; i=$((i + 1)); done

prefix="Summary:"; [ "$DRY_RUN" -eq 1 ] && prefix="Dry run summary:"
echo "$prefix $N_NEW new, $N_REPLACED replaced, $N_UNCHANGED unchanged, $N_BACKED_UP backed up, $N_SKIPPED skipped."
i=0
while [ "$i" -lt "${#BK_ROOTS[@]}" ]; do echo "Backups are under ${BK_ROOTS[$i]}/"; i=$((i + 1)); done
echo "LOCAL.md files were not touched. Nothing was deleted."
