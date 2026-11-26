# Source from an interactive zsh after wtmux.zsh. Requires rex and jq.
# wtrex <name> [--repo <checkout>] [--pr <URL>] [--base <ref>] [--detach]
# Same worktrees, options and setup hook as wtmux. Opens a Rex session labelled
# <repo>/<name> with claude and vim windows. Existing sessions are selected
# again. --detach creates the session but does not go to it.

_wtrex_session() {
  rex ls --json | jq -r --arg l "$1" \
    'first(.sessions[] | select(.label == $l) | .session_id) // empty'
}

_wtrex_enter() {
  if (( detach )); then
    print -r -- "wtrex: session $2 is ready"
  elif ! rex do session.select session_id="$1" >/dev/null 2>&1; then
    print -u2 "wtrex: session $2 is ready; open it from Rex's sidebar"
  fi
}

wtrex() {
  local name="" repo="$PWD" pr_url="" base="HEAD" root detach=0 arg
  local -a args
  for arg in "$@"; do
    if [[ "$arg" == --detach ]]; then detach=1; else args+=("$arg"); fi
  done
  _wt_parse wtrex "${args[@]}" || return
  command -v rex >/dev/null || { print -u2 'wtrex: rex is not installed'; return 1; }
  local label="${root:t}/$name" session
  session=$(_wtrex_session "$label") || return
  if [[ -z "$session" ]]; then
    local dir claude_command editor_command out
    _wt_prepare wtrex || return
    out=$(rex new "$label" --window claude --cwd "$dir" --shell none --json \
      -- "$SHELL" -lic "$claude_command; exec \$SHELL") || return
    session=$(jq -r .session_id <<<"$out")
    rex window new -s "$session" vim --cwd "$dir" --shell none --focus=false \
      -- "$SHELL" -lic "$editor_command; exec \$SHELL" >/dev/null || return
    rex do session.expand session_id="$session" >/dev/null 2>&1
  fi
  _wtrex_enter "$session" "$label"
}

# wtrex-kill [<name>] [--repo <checkout>]
# Closes all windows of the Rex session that wtrex made for <name>. With no
# name, closes the current session. The worktree and branch stay.
wtrex-kill() {
  command -v rex >/dev/null || { print -u2 'wtrex-kill: rex is not installed'; return 1; }
  local session
  if (( $# )); then
    local name="" repo="$PWD" pr_url="" base="HEAD" root
    _wt_parse wtrex-kill "$@" || return
    session=$(_wtrex_session "${root:t}/$name") || return
    [[ -n "$session" ]] || { print -u2 "wtrex-kill: no session ${root:t}/$name"; return 1; }
  else
    session="${REX_SESSION:-}"
    [[ -n "$session" ]] || { print -u2 'wtrex-kill: not in a Rex session; supply a name'; return 1; }
  fi
  rex session kill "$session"
}

(( $+functions[compdef] )) && (( $+functions[_wtmux] )) && compdef _wtmux wtrex wtrex-kill
