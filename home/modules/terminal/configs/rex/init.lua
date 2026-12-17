-- Rex 設定 (herdr 不使用。ワークスペース = セッションとして運用)
-- 見た目・フォント等は設定画面の項目のため管理しない (docs/adr/terminal-env/0008-trial-rex.md)

-- セッション切り替え (herdr の Ctrl+Tab と同じ操作)
rex.bind("ctrl+tab", "session.next")
rex.bind("ctrl+shift+tab", "session.previous")
-- セッション新規作成 (デフォルトの session.undo_close を上書き)
rex.bind("cmd+shift+t", "session.new")

-- サイドバー (herdr の Cmd+S に相当)
rex.bind("cmd+s", "client.sidebar.toggle")

-- Zen モード用フォントサイズトグル (13 <-> 18)
-- キーハンドラからは rex.client.queue を呼べないため action 化
-- ponytail: 状態は Lua 側で保持。Cmd+= 等での変更や config reload でずれる
local zen = false
rex.action{
  name = "zen_font_toggle",
  title = "Toggle Zen Font Size",
  run = function()
    zen = not zen
    rex.client.queue("client.setting.terminal.typography.size", { value = zen and 18 or 13 })
  end,
}
rex.bind("ctrl+;", "zen_font_toggle")

-- タブ間移動
rex.bind("alt+h",     "client.tab.previous")
rex.bind("alt+l",     "client.tab.next")
rex.bind("alt+left",  "client.tab.previous")
rex.bind("alt+right", "client.tab.next")

-- ペイン作成
rex.bind("cmd+shift+h", "pane.split", { direction = "left" })
rex.bind("cmd+shift+j", "pane.split", { direction = "down" })
rex.bind("cmd+shift+k", "pane.split", { direction = "up" })
rex.bind("cmd+shift+l", "pane.split", { direction = "right" })

-- ペイン間移動
rex.bind("alt+shift+h", "pane.focus", { direction = "left" })
rex.bind("alt+shift+j", "pane.focus", { direction = "down" })
rex.bind("alt+shift+k", "pane.focus", { direction = "up" })
rex.bind("alt+shift+l", "pane.focus", { direction = "right" })
