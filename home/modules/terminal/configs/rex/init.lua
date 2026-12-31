-- Rex 設定 (herdr 不使用。ワークスペース = セッションとして運用)
-- 見た目・フォント等は設定画面の項目のため管理しない (docs/adr/terminal-env/0008-trial-rex.md)

-- セッション切り替え (herdr の Ctrl+Tab と同じ操作)
rex.bind("ctrl+tab", "session.next")
rex.bind("ctrl+shift+tab", "session.previous")
-- セッション新規作成 → cdi → 移動先のディレクトリ名をセッション名に (zsh の rns と同じ流れ)
-- _rns_pick は home/modules/terminal/rex.nix で定義。切替に Remote Control は不要 (client.queue のため)
-- Rex Server の PATH に Homebrew が含まれるとは限らないためフルパスで呼ぶ
local rex_bin = "/opt/homebrew/bin/rex"
local function rex_cli(...)
  local r, err = rex.exec{ rex_bin, ... }
  if not (r and r.ok) then error("rex " .. (...) .. " failed: " .. tostring(err or (r and r.stderr))) end
  return r.stdout
end
rex.action{
  name = "rns",
  title = "New Session with cdi",
  run = function()
    local id = rex_cli("new"):gsub("%s+$", "")
    rex_cli("send", "-s", id, "_rns_pick\n")
    rex.client.queue("session.select", { session_id = id })
  end,
}
rex.bind("cmd+n", "rns")
rex.bind("cmd+shift+t", "rns") -- デフォルトの session.undo_close を上書き

-- セッション名を、フォーカス中のペインの現在のディレクトリ名に更新
rex.action{
  name = "rename_to_cwd",
  title = "Rename Session to Current Directory",
  run = function(ctx)
    local p, err = rex.call("block.method", { session_id = ctx.session_id, block_id = ctx.block_id, method = "process" })
    local cwd = p and p.foreground and p.foreground.cwd
    if not cwd then error("cannot read current directory: " .. tostring(err)) end
    local ok, e = rex.call("session.set_label", { session_id = ctx.session_id, label = cwd:match("([^/]+)/*$") or "/" })
    if not ok and e then error("rename failed: " .. tostring(e)) end
  end,
}
rex.bind("cmd+r", "rename_to_cwd")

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

-- フローティングペイン
rex.bind("alt+f", "pane.new_floating")

-- ペインの現在のディレクトリ。取れなければ親プロセス (シェル) のものを使う (sudo 実行中など)
-- ペインを開いた直後は root の login しか見えず取れないため、少し待って再試行する
-- rex.sleep は設定ファイルでは使えないため /bin/sleep で待つ
local function pane_cwd(ctx)
  local reason
  for i = 1, 5 do
    if i > 1 then rex.exec{ "/bin/sleep", "0.05" } end
    local p, err = rex.call("block.method", { session_id = ctx.session_id, block_id = ctx.block_id, method = "process" })
    local fg = p and p.foreground
    if fg and fg.cwd then return fg.cwd end
    for _, a in ipairs(p and p.ancestors or {}) do
      if a.cwd then return a.cwd end
    end
    reason = err and tostring(err) or ("foreground=" .. (fg and fg.name or "none"))
  end
  return nil, reason
end

-- フローティングペインで TUI を起動 (フォーカス中のペインのディレクトリで開く)
-- Rex Server の PATH に Homebrew は含まれないためフルパスで呼ぶ
-- command を渡すと、フルパスの代わりにそれを実行する
local function bind_float(key, cmd, command)
  rex.action{
    name = cmd .. "_float",
    title = "Open " .. cmd .. " in Floating Pane",
    run = function(ctx)
      local cwd, cwd_err = pane_cwd(ctx)
      if not cwd then error("cannot read current directory: " .. cwd_err) end
      local _, err = rex.call("session.new_layer", {
        session_id = ctx.session_id,
        bounds = { 0.05, 0.05, 0.9, 0.9 },
        focus = true,
        layout = { block = {
          flavor = "com.superlogical.terminal.shell",
          options = { command = command or { "/opt/homebrew/bin/" .. cmd }, cwd = cwd },
        } },
      })
      if err then error(cmd .. " failed: " .. tostring(err)) end
    end,
  }
  rex.bind(key, cmd .. "_float")
end
-- nvim とその中で動く lazygit の両方に PATH を通すため、ログインシェル経由で起動する
bind_float("alt+g", "lazygit", { "/bin/zsh", "-lc", "exec nvim +LazyGit" })
bind_float("alt+d", "lazydocker")
