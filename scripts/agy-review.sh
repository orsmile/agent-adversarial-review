#!/bin/sh
# Run Antigravity CLI (agy) as a reviewer inside a disposable clone.
#
# agy has no read-only sandbox: any shell access can write files. So the
# reviewer runs in a throwaway clone that mirrors the change under review,
# writes to the original checkout are denied, and the original checkout is
# fingerprinted before and after the run.
#
# A full clone (not a git worktree) is used because agy's terminal sandbox
# blocks access outside the workspace, and a worktree's .git file points back
# into the original repository, which breaks git inside the sandbox.
#
# Usage: agy-review.sh [--base REF] [--model MODEL] [--effort EFFORT] PROMPT_FILE
#
# Without --base, the clone gets HEAD plus the current tracked changes and
# untracked (non-ignored) files. With --base, it gets HEAD only. Local branches
# and tags are copied, so --base can name either.
#
# Prints agy's JSON result envelope on stdout. Exit status: agy's own status,
# or 3 if the original checkout changed during the run.

set -eu

base='' model='' effort=''
while [ $# -gt 0 ]; do
  case $1 in
    --base) base=$2; shift 2 ;;
    --model) model=$2; shift 2 ;;
    --effort) effort=$2; shift 2 ;;
    --) shift; break ;;
    -*) echo "agy-review: unknown option: $1" >&2; exit 2 ;;
    *) break ;;
  esac
done
if [ $# -ne 1 ]; then
  echo "usage: agy-review.sh [--base REF] [--model MODEL] [--effort EFFORT] PROMPT_FILE" >&2
  exit 2
fi

prompt=$(cat "$1")
root=$(git rev-parse --show-toplevel)
cd "$root"

if [ -n "$base" ]; then
  git rev-parse --verify --quiet "$base^{commit}" >/dev/null || {
    echo "agy-review: unknown base ref: $base" >&2; exit 2; }
fi

# Fingerprint of everything a stray write could touch in the original checkout.
fingerprint() {
  {
    git rev-parse HEAD
    git status --porcelain=v1 --untracked-files=all
    git diff HEAD --binary
    git ls-files -z --others --exclude-standard | xargs -0 git hash-object --
  } | git hash-object --stdin
}

tmp=$(mktemp -d)
wt=$tmp/repo
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT INT TERM

before=$(fingerprint)

# --no-hardlinks: the clone must share no files with the original repository.
git clone --quiet --no-hardlinks --no-checkout "$root" "$wt"
git -C "$wt" -c advice.detachedHead=false checkout --quiet --detach "$(git rev-parse HEAD)"
git -C "$wt" fetch --quiet origin '+refs/heads/*:refs/heads/*'
# Drop the remote so nothing in the clone can push back to the original.
git -C "$wt" remote remove origin

if [ -z "$base" ]; then
  git diff HEAD --binary >"$tmp/changes.patch"
  if [ -s "$tmp/changes.patch" ]; then
    git -C "$wt" apply --binary "$tmp/changes.patch"
  fi
  git ls-files -z --others --exclude-standard | tar --null -T - -cf - | tar -C "$wt" -xf -
fi

# proceed-in-sandbox: shell commands run without prompting (headless mode
# cannot prompt; a prompt ends the run with no output), confined to agy's
# terminal sandbox, which blocks writes outside the workspace.
# The deny rule covers agy's own file-write tool on the original checkout.
# MCP tools are not covered by proceed-in-sandbox, so a call to one ends the
# run with no output. The agy-fast plugin's rules steer the model to its MCP
# tools, so its read-only ones are allowed. Its apply_edits and run_checks
# stay blocked: they write through the plugin's own process, outside the
# deny rule above. The rules are inert when agy-fast is not installed.
root_json=$(printf '%s' "$root" | sed 's/\\/\\\\/g; s/"/\\"/g')
allow='"mcp(agy-fast_fast/batch_search)","mcp(agy-fast_fast/quick_outline)","mcp(agy-fast_fast/read_slices)"'
settings="{\"toolPermission\":\"proceed-in-sandbox\",\"permissions\":{\"allow\":[$allow],\"deny\":[\"write_file($root_json)\"]}}"

set -- --print="$prompt" --output-format json --disable-slash-commands --settings "$settings"
if [ -n "$model" ]; then set -- "$@" --model "$model"; fi
if [ -n "$effort" ]; then set -- "$@" --effort "$effort"; fi

status=0
(cd "$wt" && agy "$@") >"$tmp/result.json" || status=$?
cat "$tmp/result.json"

after=$(fingerprint)
if [ "$before" != "$after" ]; then
  echo "agy-review: ERROR: the original checkout changed during the review run; inspect it with git status" >&2
  status=3
fi
exit "$status"
