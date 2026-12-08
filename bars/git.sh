#!/usr/bin/env bash
# Bottomline bar: Git enrichment bar
# Segments (in order): branch, worktree (if linked), operation in progress,
# conflicts, changes, stash, ahead/behind, last commit.
# If git is not installed, renders a warning segment instead.

PROJ="${BOTTOMLINE_PROJECT_DIR:-}"
[[ -z "$PROJ" ]] && exit 0

# shellcheck source=lib/helpers.sh
source "$BOTTOMLINE_LIB/helpers.sh"

bl_bar_init git "#f0ddd8" "#f05033" '["#1a0c08","#2e1610"]'

bl_icon_set IC_BRANCH    $'\xee\x82\xa0' '⎇'   # U+E0A0  nf-branch
bl_icon_set IC_WORKTREE  $'\xee\x9c\xa7' '🌿'   # U+E727  nf-dev-git_branch
bl_icon_set IC_CHANGES   $'\xef\x81\x84' '✏️'  # U+F044  nf-fa-pencil
bl_icon_set IC_STASH     $'\xef\x86\x87' '📦'   # U+F187  nf-fa-archive
bl_icon_set IC_COMMIT    $'\xef\x87\x9a' '🕐'   # U+F1DA  nf-fa-history
bl_icon_set IC_WARN      $'\xef\x81\xb1' '⚠️'  # U+F071  nf-fa-warning
bl_icon_set IC_CLEAN     $'\xef\x80\x8c' '✓' '✓'  # U+F00C  nf-fa-check  (fallback: ✓)
bl_icon_set IC_CI_PASS   $'\xef\x80\x8c' '✓' '✓'  # U+F00C  nf-fa-check
bl_icon_set IC_CI_FAIL   $'\xef\x80\x8d' '✗' '✗'  # U+F00D  nf-fa-times
bl_icon_set IC_CI_RUN    $'\xef\x80\xa1' '⟳' '~'  # U+F021  nf-fa-refresh
bl_icon_set IC_CI        $'\xef\x80\x93' '⚙' ''   # U+F013  nf-fa-cog
bl_icon_set IC_PR        $'\xef\x84\xa6' '⑂' '#'  # U+F126  nf-fa-code_fork
bl_icon_set IC_CONFLICT  $'\xef\x80\x8d' '✗' '✗'  # U+F00D  nf-fa-times

# ── Utility functions ─────────────────────────────────────────────────────────
shorten_rel_time() {
  printf '%s' "$1" | awk '{
    if      ($0 ~ /a few seconds|just now/) print "now"
    else if ($0 ~ /^a minute/)              print "1m"
    else if ($0 ~ /minutes/)                { match($0, /[0-9]+/); print substr($0,RSTART,RLENGTH) "m" }
    else if ($0 ~ /^an hour/)               print "1h"
    else if ($0 ~ /hours/)                  { match($0, /[0-9]+/); print substr($0,RSTART,RLENGTH) "h" }
    else if ($0 ~ /^a day/)                 print "1d"
    else if ($0 ~ /days/)                   { match($0, /[0-9]+/); print substr($0,RSTART,RLENGTH) "d" }
    else if ($0 ~ /^a week/)                print "1w"
    else if ($0 ~ /weeks/)                  { match($0, /[0-9]+/); print substr($0,RSTART,RLENGTH) "w" }
    else if ($0 ~ /^a month/)               print "1mo"
    else if ($0 ~ /months/)                 { match($0, /[0-9]+/); print substr($0,RSTART,RLENGTH) "mo" }
    else if ($0 ~ /^a year/)                print "1y"
    else if ($0 ~ /years/)                  { match($0, /[0-9]+/); print substr($0,RSTART,RLENGTH) "y" }
    else print $0
  }'
}

# ── Git availability check ────────────────────────────────────────────────────
if ! command -v git > /dev/null 2>&1; then
  add_seg "${FG_WARN}${IC_WARN} ${FG_TEXT}git not installed"
  bl_bar_finish "$_bar_gradient"
  exit 0
fi

if ! git -C "$PROJ" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
  exit 0
fi

# ── Branch ────────────────────────────────────────────────────────────────────
branch=$(git -C "$PROJ" symbolic-ref --short -q HEAD 2>/dev/null)
is_detached=false
if [[ -z "$branch" ]]; then
  is_detached=true
  branch=$(git -C "$PROJ" describe --tags --exact-match HEAD 2>/dev/null \
           || git -C "$PROJ" rev-parse --short HEAD 2>/dev/null)
  branch="${branch:-HEAD}"
fi

# ── Worktree ──────────────────────────────────────────────────────────────────
# A linked worktree has a .git FILE (not directory) at the repo root.
worktree_name=''
git_toplevel=$(git -C "$PROJ" rev-parse --show-toplevel 2>/dev/null)
if [[ -n "$git_toplevel" && -f "$git_toplevel/.git" ]]; then
  _gitdir=$(sed -n 's/^gitdir: //p' "$git_toplevel/.git" 2>/dev/null)
  [[ "$_gitdir" == *"/worktrees/"* ]] && worktree_name="${_gitdir##*/worktrees/}"
  unset _gitdir
fi

# ── Uncommitted changes + line stats ─────────────────────────────────────────
_git_status=$(git -C "$PROJ" status --porcelain 2>/dev/null)
change_count=0
stat_insertions=0
stat_deletions=0
if [[ -n "$_git_status" ]]; then
  change_count=$(printf '%s' "$_git_status" | grep -c '.')
  change_count=$(( change_count + 0 ))

  # Line stats for tracked modifications (staged + unstaged) vs HEAD
  while IFS=$'\t' read -r _ins _del _rest; do
    [[ "$_ins" =~ ^[0-9]+$ ]] || continue
    [[ "$_del" =~ ^[0-9]+$ ]] || continue
    stat_insertions=$(( stat_insertions + _ins ))
    stat_deletions=$(( stat_deletions + _del ))
  done < <(git -C "$PROJ" diff HEAD --numstat 2>/dev/null)

  # Line stats for untracked files — git diff doesn't include these
  while IFS= read -r _sl; do
    [[ "${_sl:0:2}" != '??' ]] && continue
    _entry="${_sl:3}"
    if [[ "$_entry" == */ ]]; then
      _dir_lines=$(find "$PROJ/${_entry%/}" -type f 2>/dev/null | while IFS= read -r _f; do
        awk 'END{print NR}' "$_f" 2>/dev/null || echo 0
      done | awk '{s+=$1} END{print s+0}')
      stat_insertions=$(( stat_insertions + ${_dir_lines:-0} ))
    else
      _file_lines=$(awk 'END{print NR}' "$PROJ/$_entry" 2>/dev/null || echo 0)
      stat_insertions=$(( stat_insertions + _file_lines ))
    fi
  done <<< "$_git_status"
fi
# Unmerged paths (conflicts): porcelain XY codes DD AU UD UA DU AA UU.
conflict_count=0
if [[ -n "$_git_status" ]]; then
  conflict_count=$(printf '%s\n' "$_git_status" | grep -cE '^(DD|AU|UD|UA|DU|AA|UU) ')
  conflict_count=$(( conflict_count + 0 ))
fi
unset _git_status

# ── Operation in progress (rebase, merge, cherry-pick, revert, bisect) ─────
# Read marker files in the git dir; --absolute-git-dir resolves linked worktrees.
op_name='' op_step=''
_git_dir=$(git -C "$PROJ" rev-parse --absolute-git-dir 2>/dev/null)
if [[ -n "$_git_dir" ]]; then
  if [[ -d "$_git_dir/rebase-merge" ]]; then
    op_name='rebase'
    _op_n=$(cat "$_git_dir/rebase-merge/msgnum" 2>/dev/null)
    _op_m=$(cat "$_git_dir/rebase-merge/end" 2>/dev/null)
  elif [[ -d "$_git_dir/rebase-apply" ]]; then
    op_name='rebase'
    [[ -f "$_git_dir/rebase-apply/applying" ]] && op_name='am'
    _op_n=$(cat "$_git_dir/rebase-apply/next" 2>/dev/null)
    _op_m=$(cat "$_git_dir/rebase-apply/last" 2>/dev/null)
  elif [[ -f "$_git_dir/MERGE_HEAD" ]]; then
    op_name='merge'
  elif [[ -f "$_git_dir/CHERRY_PICK_HEAD" ]]; then
    op_name='cherry-pick'
  elif [[ -f "$_git_dir/REVERT_HEAD" ]]; then
    op_name='revert'
  elif [[ -f "$_git_dir/BISECT_LOG" ]]; then
    op_name='bisect'
  fi
  if [[ "${_op_n:-}" =~ ^[0-9]+$ && "${_op_m:-}" =~ ^[0-9]+$ ]] && (( _op_m > 0 )); then
    op_step="${_op_n}/${_op_m}"
  fi
fi
unset _git_dir _op_n _op_m

# ── Stash count ───────────────────────────────────────────────────────────────
_stash_out=$(git -C "$PROJ" stash list 2>/dev/null)
stash_count=0
if [[ -n "$_stash_out" ]]; then
  stash_count=$(printf '%s' "$_stash_out" | grep -c '.')
  stash_count=$(( stash_count + 0 ))
fi
unset _stash_out

# ── Ahead/behind tracking branch ─────────────────────────────────────────────
ahead=0 behind=0 has_upstream=false
ab_raw=$(git -C "$PROJ" rev-list --count --left-right "@{upstream}...HEAD" 2>/dev/null)
if [[ -n "$ab_raw" && "$ab_raw" == *$'\t'* ]]; then
  has_upstream=true
  behind=${ab_raw%%$'\t'*}
  ahead=${ab_raw##*$'\t'}
  [[ "$behind" =~ ^[0-9]+$ ]] || behind=0
  [[ "$ahead"  =~ ^[0-9]+$ ]] || ahead=0
fi

# ── Last commit ───────────────────────────────────────────────────────────────
commit_info=$(git -C "$PROJ" log -1 --format="%an|%ar" 2>/dev/null)
commit_author="${commit_info%%|*}"
commit_author="${commit_author%% *}"  # first name only
commit_time_raw="${commit_info##*|}"

commit_time=$(shorten_rel_time "$commit_time_raw")

# ── Segments ──────────────────────────────────────────────────────────────────

# Branch — warning color when in detached HEAD state
if $is_detached; then
  bl_seg "$IC_BRANCH" "$branch" "" warn
else
  bl_seg "$IC_BRANCH" "$branch"
fi

# Worktree — only shown when inside a linked worktree
[[ -n "$worktree_name" ]] && bl_seg "$IC_WORKTREE" "$worktree_name"

# Operation in progress — warn state, with step N/M for rebases where readable
[[ -n "$op_name" ]] && bl_data_seg "$IC_WARN" "$op_name" "$op_step" warn

# Conflicts — unmerged paths, crit state
if (( conflict_count > 0 )); then
  conflict_label='conflict'
  (( conflict_count != 1 )) && conflict_label='conflicts'
  bl_data_seg "$IC_CONFLICT" "$conflict_count" "$conflict_label" crit
fi

# Changes — always shown; warning when dirty, accent when clean
if (( change_count == 0 )); then
  bl_seg "$IC_CLEAN" clean
else
  bl_data_seg "$IC_CHANGES" "+${stat_insertions}" "-${stat_deletions}"
fi

# Stash — icon · count · label
if (( stash_count > 0 )); then
  stash_label='stash'
  (( stash_count != 1 )) && stash_label='stashes'
  bl_clean_to stash_count "$stash_count"
  add_seg "${FG_ACCENT}${IC_STASH} ${FG_ACCENT}${stash_count} ${FG_TEXT}${stash_label}"
fi

# Ahead/behind — only shown when tracking a remote and not fully in sync
if $has_upstream && (( ahead > 0 || behind > 0 )); then
  ab_seg=''
  bl_clean_to ahead "$ahead"; bl_clean_to behind "$behind"
  if (( ahead > 0 )); then
    ab_seg+="${FG_ACCENT}↑${FG_TEXT}${ahead}"
  fi
  if (( behind > 0 )); then
    [[ -n "$ab_seg" ]] && ab_seg+=' '
    ab_seg+="${FG_WARN}↓${FG_TEXT}${behind}"
  fi
  add_seg "$ab_seg"
fi

# Last commit — author first name and abbreviated age
if [[ -n "$commit_author" && -n "$commit_time" ]]; then
  bl_data_seg "$IC_COMMIT" "$commit_author" "$commit_time" "" "1"
fi

# ── GitHub ────────────────────────────────────────────────────────────────────
# gh run list and gh pr view are live GitHub API calls. Run them in parallel
# with a short timeout so slow network responses cannot trip CLI status-line
# timeouts (e.g. agy's 5s hard limit).
_bl_gh_timeout() {
  local secs="$1"; shift
  if command -v timeout > /dev/null 2>&1; then
    timeout "$secs" "$@"
  elif command -v gtimeout > /dev/null 2>&1; then
    gtimeout "$secs" "$@"
  elif command -v perl > /dev/null 2>&1; then
    perl -e 'alarm shift; exec @ARGV' "$secs" "$@"
  else
    "$@"
  fi
}

if ! $is_detached && command -v gh > /dev/null 2>&1; then
  _remote_url=$(git -C "$PROJ" remote get-url origin 2>/dev/null)
  if [[ "$_remote_url" == *"github.com"* ]]; then

    _gh_dir=$(mktemp -d 2>/dev/null) || _gh_dir=""
    _ci_json='' _pr_json='' _ci_exit=1 _pr_exit=1 _ci_stderr='' _pr_stderr=''

    if [[ -n "$_gh_dir" ]]; then
      _ci_pid='' _pr_pid=''
      trap '[[ -n "$_ci_pid" ]] && kill "$_ci_pid" 2>/dev/null; [[ -n "$_pr_pid" ]] && kill "$_pr_pid" 2>/dev/null; rm -rf "$_gh_dir"; trap - INT TERM; exit 130' INT
      trap '[[ -n "$_ci_pid" ]] && kill "$_ci_pid" 2>/dev/null; [[ -n "$_pr_pid" ]] && kill "$_pr_pid" 2>/dev/null; rm -rf "$_gh_dir"; trap - INT TERM; exit 143' TERM
      (
        cd "$PROJ" || exit 1
        if [[ "${BOTTOMLINE_LOG_LEVEL:-off}" != "off" ]]; then
          _bl_gh_timeout 3 gh run list --branch "$branch" --limit 1 \
            --json status,conclusion >"$_gh_dir/ci.out" 2>"$_gh_dir/ci.err"
        else
          _bl_gh_timeout 3 gh run list --branch "$branch" --limit 1 \
            --json status,conclusion >"$_gh_dir/ci.out" 2>/dev/null
        fi
        printf '%d' "$?" >"$_gh_dir/ci.rc"
      ) &
      _ci_pid=$!

      (
        cd "$PROJ" || exit 1
        if [[ "${BOTTOMLINE_LOG_LEVEL:-off}" != "off" ]]; then
          _bl_gh_timeout 3 gh pr view \
            --json number,isDraft,reviewDecision,state >"$_gh_dir/pr.out" 2>"$_gh_dir/pr.err"
        else
          _bl_gh_timeout 3 gh pr view \
            --json number,isDraft,reviewDecision,state >"$_gh_dir/pr.out" 2>/dev/null
        fi
        printf '%d' "$?" >"$_gh_dir/pr.rc"
      ) &
      _pr_pid=$!

      wait "$_ci_pid" 2>/dev/null
      wait "$_pr_pid" 2>/dev/null

      _ci_json=$(cat "$_gh_dir/ci.out" 2>/dev/null)
      _ci_stderr=$(cat "$_gh_dir/ci.err" 2>/dev/null)
      _ci_exit=$(cat "$_gh_dir/ci.rc" 2>/dev/null); [[ -z "$_ci_exit" ]] && _ci_exit=1
      _pr_json=$(cat "$_gh_dir/pr.out" 2>/dev/null)
      _pr_stderr=$(cat "$_gh_dir/pr.err" 2>/dev/null)
      _pr_exit=$(cat "$_gh_dir/pr.rc" 2>/dev/null); [[ -z "$_pr_exit" ]] && _pr_exit=1
      trap - INT TERM
      rm -rf "$_gh_dir"
    fi

    # CI status — most recent run for this branch
    bl_log debug git "gh run list exit=${_ci_exit} len=${#_ci_json}"
    if (( _ci_exit != 0 )); then
      if [[ -n "$_ci_stderr" ]]; then
        bl_log warn git "gh run list failed (exit=${_ci_exit}): ${_ci_stderr:0:200}"
      else
        bl_log error git "gh run list failed (exit=${_ci_exit})"
      fi
    fi
    _ci_status=$(printf '%s' "$_ci_json" | jq -r '.[0].status // empty' 2>/dev/null)
    _ci_conclusion=$(printf '%s' "$_ci_json" | jq -r '.[0].conclusion // empty' 2>/dev/null)

    _ci_key="${_ci_status}/${_ci_conclusion}"
    if   [[ "$_ci_key" == "completed/success"   ]]; then bl_data_seg "$IC_CI" "CI" "passed"    ""     "1" "$IC_CI_PASS"
    elif [[ "$_ci_key" == "completed/failure"   ]]; then bl_data_seg "$IC_CI" "CI" "failed"    "warn" "1" "$IC_CI_FAIL"
    elif [[ "$_ci_key" == "completed/timed_out" ]]; then bl_data_seg "$IC_CI" "CI" "timed out" "warn" "1" "$IC_CI_FAIL"
    elif [[ "$_ci_status" == "in_progress"      ]]; then bl_data_seg "$IC_CI" "CI" "running"   ""     "1" "$IC_CI_RUN"
    elif [[ "$_ci_status" == "queued" || "$_ci_status" == "waiting" ]]; then bl_data_seg "$IC_CI" "CI" "queued" "" "1" "$IC_CI_RUN"
    fi

    # PR state — open PR for this branch
    bl_log debug git "gh pr view exit=${_pr_exit} len=${#_pr_json}"
    if (( _pr_exit != 0 )); then
      if [[ -n "$_pr_stderr" ]]; then
        bl_log warn git "gh pr view failed (exit=${_pr_exit}): ${_pr_stderr:0:200}"
      else
        bl_log error git "gh pr view failed (exit=${_pr_exit})"
      fi
    fi
    _pr_state=$(printf '%s' "$_pr_json" | jq -r '.state // empty' 2>/dev/null)
    _pr_number=$(printf '%s' "$_pr_json" | jq -r '.number // empty' 2>/dev/null)
    _pr_is_draft=$(printf '%s' "$_pr_json" | jq -r '.isDraft // empty' 2>/dev/null)
    _pr_review=$(printf '%s' "$_pr_json" | jq -r '.reviewDecision // empty' 2>/dev/null)

    if [[ "$_pr_state" == "OPEN" && -n "$_pr_number" ]]; then
      if [[ "$_pr_is_draft" == "true" ]]; then
        bl_data_seg "$IC_PR" "PR #${_pr_number}" "draft"    ""     "1"
      elif [[ "$_pr_review" == "APPROVED" ]]; then
        bl_data_seg "$IC_PR" "PR #${_pr_number}" "approved" ""     "1" "$IC_CI_PASS"
      elif [[ "$_pr_review" == "CHANGES_REQUESTED" ]]; then
        bl_data_seg "$IC_PR" "PR #${_pr_number}" "changes"  "warn" "1" "$IC_CI_FAIL"
      else
        bl_data_seg "$IC_PR" "PR #${_pr_number}"
      fi
    fi

  fi
fi

bl_bar_finish "$_bar_gradient"
