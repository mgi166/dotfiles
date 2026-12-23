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

-- 移植できなかったもの (Rex に対応するアクションが無い):
--   bind r refresh-client
--   bind i display-panes
--   bind C-w choose-window
--   bind s setw synchronize-panes
--   bind -T copy-mode M-w / C-w copy-pipe-and-cancel "pbcopy"
--   status bar / history-limit / escape-time などの set オプション
