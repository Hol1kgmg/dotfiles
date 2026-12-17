---
status: 'proposed'
date: '2026-12-17'
decision-makers: 'Hol1kgmg'
---

# Rex を試用する

## Context and Problem Statement

[Rex](https://www.superlogical.com/rex) は libghostty ベースのターミナルで、セッションを Rex Server 上に保持するマルチプレクサを内蔵する(切断・再起動後もセッションが残る)。
現行の WezTerm / kitty + herdr 構成と比較するため、試用する。

## Decision Outcome

Homebrew 公式 cask `rex-app`(安定版)で並行導入する。herdr は使わず、Rex 内蔵の多重化で **ワークスペース = セッション** として運用する(Rex の階層はセッション > ウィンドウ > タブ > ペインで、herdr のワークスペース > タブ > ペインと対応する)。

`init.lua` で宣言できるキーバインドのみ dotfiles で管理し、設定画面でしか変更できない項目(フォント・テーマ・透過・ツールバー・Option as Alt 等)は管理対象外としてデフォルトのまま使う。

| キー | アクション | 備考 |
|---|---|---|
| Ctrl+Tab / Ctrl+Shift+Tab | `session.next` / `session.previous` | herdr のワークスペース切替と同じ操作。デフォルトの tab 切替は Cmd+Shift+] / [ で残る |
| Cmd+Shift+T | `session.new` | デフォルトの `session.undo_close` を上書き(パレットからは実行可) |
| Cmd+K / Cmd+N | デフォルト(`session.switch` / `session.new`)のまま | |
| Cmd+S | `client.sidebar.toggle` | herdr のサイドバーに相当 |
| Ctrl+; | `zen_font_toggle`(独自 action) | Zen モード用にフォント 13 ⇔ 18 を切替 |
| Alt+H / Alt+L、Alt+← / Alt+→ | `client.tab.previous` / `client.tab.next` | シェルの Alt+矢印(単語移動)は使えなくなる |
| Cmd+Shift+H/J/K/L | `pane.split`(left / down / up / right) | |
| Alt+Shift+H/J/K/L | `pane.focus`(left / down / up / right) | |

採否は試用後に本 ADR の status を `accepted` / `rejected` へ更新して確定する。

### Consequences

- Good, because cask で宣言的に管理でき、`rex` CLI と zsh 補完も同時に入る
- Good, because 既存ターミナルの設定は変更しないため、いつでも戻れる
- Neutral, because スナップショット版 `rex-app@snapshot` は使わない
- Neutral, because アプリは自動更新(`auto_updates`)のため、バージョンは Homebrew ではなくアプリ側で上がる

## Implementation Plan

- **Affected paths**:
  - `nix-darwin/homebrew/cask/default.nix`(`"rex-app"` 追加)
  - `home/modules/terminal/configs/rex/init.lua`(新規)
  - `home/modules/terminal/rex.nix`(新規、`xdg.configFile."rex"` で配置)
  - `home/modules/terminal/default.nix`(imports に `./rex.nix` 追加)
- **Patterns to avoid**: 設定画面専用の項目を dotfiles に持ち込まない
- **Known limitations**(試用中に判明):
  - キーに直接 bind した Lua 関数からは `rex.client.queue` を呼べない(`a key handler cannot queue client actions`)。クライアント action を呼ぶ処理は `rex.action` の `run` 内に書いて bind する
  - `rex.set` は現状 `resume.*` 専用で、ダークモード固定(`client.setting.interface.appearance.scheme`)等の外観は `init.lua` で設定できない
  - `session.new_split` の `ratio` を指定した action(左 33% 分割)はペインは作成されるが 50% になったため見送り、`pane.split` を使う
  - CLI から client action を実行(`rex -C <client> do ...`)するには Rex.app の Settings > General で Remote Control を有効にする必要がある
  - 設定エラーは `rex whoami` の `log:` に出るサーバーログで確認できる
- **Migration steps**:
  1. `sudo darwin-rebuild switch --flake .#default --impure`
  2. `home-manager switch --flake .#$(whoami) --impure`
  3. 設定は自動リロードされないため `rex config reload`(または `rex config check` で検証)

### Verification

- [x] Rex.app が起動する
- [ ] Ctrl+Tab / Ctrl+Shift+Tab でセッションが切り替わる(macOS に横取りされない)
- [ ] Cmd+S でサイドバーが開閉する
- [x] Ctrl+; でフォントが 13 ⇔ 18 に切り替わる
- [x] タブ間移動・ペイン作成・ペイン間移動が動く
- [ ] Cmd+Shift+T でセッションが新規作成される
- [ ] 日本語 IME の preedit が正しく描画される
