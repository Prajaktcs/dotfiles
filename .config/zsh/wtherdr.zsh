# Source from an interactive zsh after wtmux.zsh. Requires herdr and jq.
# wtherdr <name> [--repo <checkout>] [--pr <URL>] [--base <ref>]
# Same worktrees, options and setup hook as wtmux. Opens a herdr workspace
# labelled <repo>/<name> with claude, omp and vim tabs. Existing workspaces
# are focused again.

wtherdr() {
  local name="" repo="$PWD" pr_url="" base="HEAD" root
  _wt_parse wtherdr "$@" || return
  herdr status server 2>/dev/null | grep -q 'status: running' || {
    print -u2 'wtherdr: no herdr server is running; start herdr first'; return 1
  }
  local label="${root:t}/$name" ws
  ws=$(herdr workspace list | jq -r --arg l "$label" \
    'first(.result.workspaces[] | select(.label == $l) | .workspace_id) // empty') || return
  if [[ -z "$ws" ]]; then
    local dir claude_command editor_command out tab pane
    _wt_prepare wtherdr || return
    out=$(herdr workspace create --cwd "$dir" --label "$label" --no-focus) || return
    ws=$(jq -r .result.workspace.workspace_id <<<"$out")
    tab=$(jq -r .result.tab.tab_id <<<"$out")
    pane=$(jq -r .result.root_pane.pane_id <<<"$out")
    herdr tab rename "$tab" claude >/dev/null || return
    herdr pane run "$pane" "$claude_command" >/dev/null || return
    out=$(herdr tab create --workspace "$ws" --cwd "$dir" --label omp --no-focus) || return
    herdr pane run "$(jq -r .result.root_pane.pane_id <<<"$out")" omp >/dev/null || return
    out=$(herdr tab create --workspace "$ws" --cwd "$dir" --label vim --no-focus) || return
    herdr pane run "$(jq -r .result.root_pane.pane_id <<<"$out")" "$editor_command" >/dev/null || return
    herdr tab focus "$tab" >/dev/null || return
  fi
  herdr workspace focus "$ws" >/dev/null || return
  [[ "${HERDR_ENV:-}" == 1 ]] || herdr
}

(( $+functions[compdef] )) && (( $+functions[_wtmux] )) && compdef _wtmux wtherdr
