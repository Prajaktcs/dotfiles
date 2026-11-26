-- Migrated from ~/.tmux.conf and ~/.config/herdr/config.toml

-- tmux
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>r", "client.config.reload")
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+down", "pane.resize", { amount = 20, direction = "down" })
rex.bind("ctrl+up", "pane.resize", { amount = 20, direction = "up" })
rex.bind("ctrl+right", "pane.resize", { amount = 10, direction = "right" })
rex.bind("ctrl+left", "pane.resize", { amount = 10, direction = "left" })

-- tmux's default window keys, which the config relied on without binding.
-- client.tab.next and .previous walk every session, so these stay in one,
-- and wrap at the ends the way tmux does.
local function focus_tab(pick)
  local view, err = rex.session.view{}
  if err ~= nil then error(err, 0) end
  local windows = view.windows or {}
  if #windows == 0 then return end
  local current = 1
  for index, window in ipairs(windows) do
    if window.window_id == view.active_window_id then
      current = index
      break
    end
  end
  local target = windows[pick(current, #windows)]
  if target == nil then return end
  local _, focus_err = rex.session.focus_window{ window_id = target.window_id }
  if focus_err ~= nil then error(focus_err, 0) end
  -- The app keeps its own tab per session, so ask it to follow. A key press
  -- is allowed; from the CLI this needs Remote Control and reports an error
  -- even though the tab has moved. pcall covers having no client at all.
  pcall(rex.client.queue, "session.select", {
    session_id = view.session_id,
    window_id = target.window_id,
  })
end

rex.action{
  name = "tab_next_in_session",
  title = "Show Next Tab in Session",
  run = function()
    focus_tab(function(current, count) return current % count + 1 end)
  end,
}

rex.action{
  name = "tab_previous_in_session",
  title = "Show Previous Tab in Session",
  run = function()
    focus_tab(function(current, count) return (current - 2) % count + 1 end)
  end,
}

rex.action{
  name = "tab_goto_in_session",
  title = "Go to Tab in Session",
  args = { index = "integer" },
  run = function(_, args)
    focus_tab(function() return args.index end)
  end,
}

rex.bind("ctrl+a>n", "tab_next_in_session")
rex.bind("ctrl+a>p", "tab_previous_in_session")
rex.bind("ctrl+a>l", "client.tab.recent.in_session")
rex.bind("ctrl+a>w", "pane.go_to")
for index = 1, 9 do
  rex.bind("ctrl+a>" .. index, "tab_goto_in_session", { index = index })
end

-- Herdr
rex.bind("ctrl+a>v", "pane.split", { direction = "right" })
rex.bind("ctrl+a>s", "session.switch")
rex.bind("ctrl+a>g", "session.switch")
rex.bind("ctrl+a>,", "client.settings")

rex.bind("ctrl+a>shift+r", "client.mode.enter", { name = "resize" })
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Rex restores layouts but not the programs in them; put Claude back.
rex.exec.start({ os.getenv("HOME") .. "/.config/rex/bin/relaunch-claude" }, { detach = true })
