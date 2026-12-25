-- Rex config ported from ~/.tmux.conf
-- prefix: C-q (tmux: set-option -g prefix C-q)

local prefix = "ctrl+q"

local function pbind(key, action, args)
  rex.bind(prefix .. ">" .. key, action, args)
end

-- C-q を二回押すと C-q をそのまま送る (tmux: bind C-q send-prefix)
pbind("ctrl+q", "pane.send_key", { key = "ctrl+q" })

-- 設定のリロード (tmux: bind R source-file ~/.tmux.conf)
pbind("shift+r", "client.config.reload")

-- 新しい window(= Rex の tab) (tmux: bind c new-window)
pbind("c", "client.tab.new")

-- pane を一枚にする (tmux: bind 1 break-pane)
pbind("1", "pane.move_to_new_tab")

-- pane を水平分割 (tmux: bind 2 split-window -v)
pbind("2", "pane.split.down")

-- pane を垂直分割 (tmux: bind 3 split-window -h)
pbind("3", "pane.split.right")

-- pane の移動 (vi like) (tmux: bind -r C-h/C-j/C-k/C-l select-pane)
pbind("ctrl+h", "pane.focus", { direction = "left" })
pbind("ctrl+j", "pane.focus", { direction = "down" })
pbind("ctrl+k", "pane.focus", { direction = "up" })
pbind("ctrl+l", "pane.focus", { direction = "right" })

-- pane のリサイズ (tmux: bind -r H/J/K/L resize-pane 1)
pbind("shift+h", "pane.resize", { direction = "left", amount = 1 })
pbind("shift+j", "pane.resize", { direction = "down", amount = 1 })
pbind("shift+k", "pane.resize", { direction = "up", amount = 1 })
pbind("shift+l", "pane.resize", { direction = "right", amount = 1 })

-- window(= tab) の移動 (tmux: bind C-p previous-window / C-n next-window)
pbind("ctrl+p", "client.tab.previous")
pbind("ctrl+n", "client.tab.next")
pbind("p", "client.tab.previous")
pbind("n", "client.tab.next")

-- pane の終了 (tmux: bind k kill-pane)
-- pane.close は tab 最後の pane を閉じないので、最後の一枚なら tab ごと閉じる
-- (Rex の window = tab。floating layer の block も数える)
local function window_block_count(view, block_id)
  for _, win in ipairs(view.windows or {}) do
    local count, found = 0, false
    for _, layer in ipairs(win.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        count = count + 1
        if b.block_id == block_id then found = true end
      end
    end
    if found then return count end
  end
  return nil
end

rex.action{
  name  = "close_pane_or_tab",
  title = "Close Pane or Tab",
  run   = function(ctx, args)
    local view, err = rex.session.view{}
    local n = view and window_block_count(view, ctx.block_id)
    if n == 1 then
      rex.client.queue("client.tab.close")
    else
      rex.client.queue("pane.close")
    end
  end,
}
pbind("k", "close_pane_or_tab")

-- サイドバーの agent 一覧 (Rex 組み込みの activity。Needs you / Done / Working / Idle で並ぶ)
-- 状態は Claude Code などが OSC 7501 で報告する program status から作られる
pbind("a", "client.sidebar.activity.toggle")
-- 並べ方の切り替え: 優先度順 / session ごと
pbind("shift+a", "client.sidebar.activity.by_priority")
pbind("ctrl+a", "client.sidebar.activity.by_session")

-- C-y で paste (tmux: bind -n C-y paste-buffer)
rex.bind("ctrl+y", "pane.paste")

-- bind -r の代替: Rex にはリピートタイマーが無いので repeat モードで連続操作する
-- C-q r で入り、escape / enter で抜ける
rex.mode("repeat", { exclusive = true })
pbind("r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/enter", "client.mode.exit")

rex.bind("repeat/ctrl+h", "pane.focus", { direction = "left" })
rex.bind("repeat/ctrl+j", "pane.focus", { direction = "down" })
rex.bind("repeat/ctrl+k", "pane.focus", { direction = "up" })
rex.bind("repeat/ctrl+l", "pane.focus", { direction = "right" })

rex.bind("repeat/shift+h", "pane.resize", { direction = "left", amount = 1 })
rex.bind("repeat/shift+j", "pane.resize", { direction = "down", amount = 1 })
rex.bind("repeat/shift+k", "pane.resize", { direction = "up", amount = 1 })
rex.bind("repeat/shift+l", "pane.resize", { direction = "right", amount = 1 })

-- copy mode (tmux: prefix [ / mode-keys emacs の copy-mode テーブル)
-- Rex 組み込みの copy mode に入ると同時に、emacs キーを割り当てた "copy" モードにも入る。
-- copy mode を抜ける操作では "copy" モードも一緒に抜けるよう、アクションをまとめて queue する
local function chain(name, title, steps)
  rex.action{
    name  = name,
    title = title,
    run   = function(ctx, args)
      for _, s in ipairs(steps) do
        rex.client.queue(s[1], s[2])
      end
    end,
  }
end

chain("copy_mode_enter", "Copy Mode (tmux emacs keys)", {
  { "pane.copy_mode.enter" },
  { "client.mode.enter", { name = "copy" } },
})
chain("copy_mode_cancel", "Exit Copy Mode (tmux emacs keys)", {
  { "pane.copy_mode.exit" },
  { "client.mode.exit_all" },
})
-- tmux: bind -T copy-mode M-w / C-w copy-pipe-and-cancel "pbcopy"
chain("copy_mode_copy", "Copy Selection and Exit Copy Mode", {
  { "pane.copy_mode.yank" },
  { "client.mode.exit_all" },
})
chain("copy_mode_copy_eol", "Copy to End of Line and Exit Copy Mode", {
  { "pane.copy_mode.copy_to_line_end" },
  { "client.mode.exit_all" },
})

rex.mode("copy", { exclusive = true })
pbind("[", "copy_mode_enter")

local function cbind(key, action, args)
  rex.bind("copy/" .. key, action, args)
end
local function move(key, to)
  cbind(key, "pane.copy_mode.move", { to = to })
end

-- 抜ける
cbind("q", "copy_mode_cancel")
cbind("esc", "copy_mode_cancel")
cbind("ctrl+c", "copy_mode_cancel")
cbind("ctrl+g", "copy_mode_cancel")

-- カーソル移動
move("ctrl+f", "right")
move("ctrl+b", "left")
move("ctrl+n", "down")
move("ctrl+p", "up")
move("right", "right")
move("left", "left")
move("down", "down")
move("up", "up")
move("alt+f", "word_end")
move("alt+b", "word_backward")
move("ctrl+a", "line_start")
move("ctrl+e", "line_end")
move("home", "line_start")
move("end", "line_end")
move("alt+m", "line_first_non_blank")
move("alt+r", "screen_middle")
move("alt+shift+[", "paragraph_backward") -- M-{
move("alt+shift+]", "paragraph_forward")  -- M-}

-- スクロール
move("ctrl+v", "page_down")
move("alt+v", "page_up")
move("page_down", "page_down")
move("page_up", "page_up")
move("ctrl+down", "scroll_down")
move("ctrl+up", "scroll_up")
move("alt+shift+,", "history_top")    -- M-<
move("alt+shift+.", "history_bottom") -- M->

-- 検索 (C-s / C-r, n / N で次 / 前)
cbind("ctrl+s", "pane.copy_mode.search", { direction = "forward" })
cbind("ctrl+r", "pane.copy_mode.search", { direction = "backward" })
cbind("n", "pane.copy_mode.search_again", { direction = "same" })
cbind("shift+n", "pane.copy_mode.search_again", { direction = "opposite" })

-- 行内の文字ジャンプ (f / F / t / T, ; / , で繰り返し)
cbind("f", "pane.copy_mode.find", { direction = "forward" })
cbind("shift+f", "pane.copy_mode.find", { direction = "backward" })
cbind("t", "pane.copy_mode.find", { direction = "forward", till = true })
cbind("shift+t", "pane.copy_mode.find", { direction = "backward", till = true })
cbind(";", "pane.copy_mode.find_again", { direction = "same" })
cbind(",", "pane.copy_mode.find_again", { direction = "opposite" })

-- 選択とコピー
cbind("ctrl+space", "pane.copy_mode.select", { mode = "char" })
cbind("shift+r", "pane.copy_mode.select", { mode = "block" })
cbind("ctrl+x", "pane.copy_mode.swap_ends")
cbind("alt+w", "copy_mode_copy")
cbind("ctrl+w", "copy_mode_copy")
cbind("ctrl+k", "copy_mode_copy_eol")

-- 繰り返し回数 (tmux: 1-9 / M-1..M-9)
for d = 0, 9 do
  cbind(tostring(d), "pane.copy_mode.count", { digit = d })
end

-- 移植できなかったもの (Rex に対応するアクションが無い):
--   bind r refresh-client
--   bind i display-panes
--   bind C-w choose-window
--   bind s setw synchronize-panes
--   status bar / history-limit / escape-time などの set オプション

-- rex-workspaces: リポジトリごとに session、worktree ごとに tab
-- (https://github.com/babarot/rex-workspaces, brew install babarot/tap/rex-workspaces)
-- Rex サーバーの PATH には ~/.homebrew/bin が入らないので、コマンドはフルパスで書く
local brew_prefix = os.getenv("HOMEBREW_PREFIX") or (os.getenv("HOME") .. "/.homebrew")
local rw_lua = brew_prefix .. "/share/rex-workspaces/lua/"
package.path = rw_lua .. "?.lua;" .. rw_lua .. "?/init.lua;" .. package.path

local ok, workspaces = pcall(require, "rex-workspaces")
if ok then
  local ws_opts = {
    bin   = brew_prefix .. "/bin/rex-workspaces",
    repos = brew_prefix .. "/bin/ghq list --full-path",
    -- 既定の layout (claude + shell) を上下分割にし、claude をフルパスにして書いたもの
    layout = function(wt)
      local prompt = wt.vars.prompt
      local run = brew_prefix .. [[/bin/claude "$@"; exec "${SHELL:-/bin/sh}" -l]]
      local agent = prompt and { "sh", "-c", run, "sh", "--", prompt } or run
      -- 上に shell (40%)、下に claude (60%)
      return rex.layout.vertical(0.4,
        workspaces.pane(wt),
        workspaces.pane(wt, agent, { label = "agent" }))
    end,
  }
  workspaces.setup(ws_opts)

  -- 新しく作る session の最初のタブを、shell 一枚ではなく main checkout での
  -- claude + shell (worktree と同じ layout) にする。
  -- プラグインに設定項目が無いので sessions.open を差し替えている (プラグイン更新時は要確認)
  local ws_sessions = require("rex-workspaces.sessions")
  ws_sessions.open = function(root)
    local label = ws_sessions.label(root)
    local found = ws_sessions.find(label)
    if found then return found, label end
    local made, err = rex.call("session.create", {
      label = label,
      initial_windows = { { layout = ws_opts.layout({ path = root, vars = {} }) } },
    })
    if made == nil then error("rex-workspaces: " .. (err or "can't create the session"), 0) end
    return made.session_id, label
  end

  -- workspaces_open は focused pane がリポジトリ外 (~ など) だと失敗するので、
  -- その場合はリポジトリを選ばせてから、そのリポジトリに worktree を作る
  local ws_host = require("rex-workspaces.host")
  local ws_picker = require("rex-workspaces.picker")
  local ws_worktree = require("rex-workspaces.worktree")
  rex.action{
    name  = "workspaces_open_anywhere",
    title = "Workspaces: New Worktree (pick repo if needed)…",
    run   = function(ctx, args)
      local ok, dir = pcall(ws_host.pane_dir)
      if ok and ws_worktree.repo(dir) then
        rex.client.queue("workspaces_open")
        return
      end
      local repo = ws_picker.ask_repo(ctx, ws_opts)
      if repo == nil then return end
      rex.client.queue("workspaces_open", { repo = repo })
    end,
  }

  -- C-q cmd+n: リポジトリを選んで session として開く
  pbind("cmd+n", "workspaces_open_repo")
  -- C-q shift+cmd+n: 新しい worktree を tab で開く
  pbind("shift+cmd+n", "workspaces_open_anywhere")
end
