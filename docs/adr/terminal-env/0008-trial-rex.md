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
| Cmd+N / Cmd+Shift+T | `rns`(独自 action) | 新規セッション → `cdi` → ディレクトリ名をセッション名に。Cmd+Shift+T はデフォルトの `session.undo_close` を上書き(パレットからは実行可) |
| Cmd+K | デフォルト(`session.switch`)のまま | |
| Cmd+R | `rename_to_cwd`(独自 action) | セッション名をフォーカス中のペインの現在のディレクトリ名に更新(kitty では設定の再読み込み。Rex は自動化したため不要) |
| Cmd+S | `client.sidebar.toggle` | herdr のサイドバーに相当 |
| Ctrl+; | `zen_font_toggle`(独自 action) | Zen モード用にフォント 13 ⇔ 18 を切替 |
| Alt+H / Alt+L、Alt+← / Alt+→ | `client.tab.previous` / `client.tab.next` | シェルの Alt+矢印(単語移動)は使えなくなる |
| Cmd+Shift+H/J/K/L | `pane.split`(left / down / up / right) | |
| Alt+Shift+H/J/K/L | `pane.focus`(left / down / up / right) | |

セッション作成用に zsh 関数 `rns [クエリ]`(キーバインドの `rns` action も同じ流れで、入力するコマンド `_rns_pick` を共有する) を `home/modules/terminal/rex.nix` で定義する。`rex new` で新規セッションを作って `rex do session.select` で切り替え、`rex send` でそのシェルに `cdi` を実行させ、移動先のディレクトリ名をセッション名にする(`cdi` をキャンセルした場合も、その時点のディレクトリ名になる)。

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
  - CLI から client action を実行(`rex do ...`)するには Rex.app の Settings > General で **Remote Control を有効にする必要がある**(`rns` のセッション切替が依存。オフだと `Rex.app is not accepting actions`)
  - `rex do` の引数は JSON ではなく `KEY=VALUE` で渡す。`session.select` の `session_id` は短縮 ID 不可、`rex new` が返す完全な ID を使う
  - 設定エラーは `rex whoami` の `log:` に出るサーバーログで確認できる
- **Migration steps**:
  1. `sudo darwin-rebuild switch --flake .#default --impure`
  2. `home-manager switch --flake .#$(whoami) --impure`
  3. Rex.app の Settings > General で Remote Control をオンにする(設定画面専用のため dotfiles 管理外)
  4. `init.lua` の変更は `home-manager switch` 時に自動で `rex config reload` される(`rex.nix` の `onChange`)。Rex 自体はファイルの変更を監視しない。検証は `rex config check`
  5. [エージェント用スキル](https://www.superlogical.com/rex/docs/automate/agent-skill)は `home-manager switch` 時に `rex skill setup` で導入・更新される(`rex.nix` の `home.activation.rexAgentSkill`)。Codex は初回のみ `/hooks` で Rex のフックを承認する
- **エージェント用スキルの方針**:
  - スキルは `rex` 本体に同梱され、フックの書き込み先(`~/.claude/settings.json`、`~/.codex/hooks.json`)は他ツールも書き込むため、ファイルはリポジトリで管理しない
  - セッション名はディレクトリ名で管理するため、`--session-naming` は付けない
  - 試用をやめるときは `rexAgentSkill` を削除してから `rex skill remove` を実行する

### Verification

- [x] Rex.app が起動する
- [ ] Ctrl+Tab / Ctrl+Shift+Tab でセッションが切り替わる(macOS に横取りされない)
- [ ] Cmd+S でサイドバーが開閉する
- [x] Ctrl+; でフォントが 13 ⇔ 18 に切り替わる
- [x] タブ間移動・ペイン作成・ペイン間移動が動く
- [ ] Cmd+N / Cmd+Shift+T で新規セッションに切り替わり、`cdi` が起動する
- [x] `rns` で新規セッションに切り替わり、`cdi` で選んだディレクトリ名がセッション名になる
- [ ] Cmd+R でセッション名が現在のディレクトリ名になる
- [ ] 日本語 IME の preedit が正しく描画される
- [x] `rex skill status` で Claude Code / Codex / OpenCode のスキルが `current` になる
