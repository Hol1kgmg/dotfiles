{ lib, ... }:
let
  numbered = prefix: count: map (n: "${prefix}-${toString n}") (lib.range 1 count);

  # 既定で割り当て済みのショートカット
  defaultShortcuts = [
    "cycle-layout"
    "cycle-layout-backward"
    "select-tall-layout"
    "select-wide-layout"
    "select-fullscreen-layout"
    "select-column-layout"
    "focus-screen-ccw"
    "focus-screen-cw"
    "shrink-main"
    "expand-main"
    "increase-main"
    "decrease-main"
    "focus-ccw"
    "focus-cw"
    "focus-main"
    "swap-screen-ccw"
    "swap-screen-cw"
    "swap-ccw"
    "swap-cw"
    "swap-main"
    "throw-space-left"
    "throw-space-right"
    "toggle-float"
    "display-current-layout"
    "toggle-tiling"
    "reevaluate-windows"
    "toggle-focus-follows-mouse"
    "reset-layouts"
    "relaunch-amethyst"
  ]
  ++ numbered "focus-screen" 5
  ++ numbered "throw-screen" 5
  ++ numbered "throw-space" 10;
in
{
  # Amethyst - マウスオーバーでのフォーカス移動専用
  # インストールはHomebrewで管理 (nix-darwin/homebrew/cask)
  # ウィンドウ配置とキーバインドはrectangle.nixで管理
  # 要: プライバシーとセキュリティ → システムとアプリの保護の上書き でAmethystを許可

  # JSONはYAMLのサブセットなのでそのまま読み込める
  xdg.configFile."amethyst/amethyst.yml".text = builtins.toJSON (
    {
      focus-follows-mouse = true;
      start-with-tiling-disabled = true;
      enables-layout-hud = false;
      enables-layout-hud-on-space-change = false;
    }
    // lib.genAttrs defaultShortcuts (_: false)
  );

  launchd.agents.amethyst = {
    enable = true;
    config = {
      ProgramArguments = [ "/Applications/Amethyst.app/Contents/MacOS/Amethyst" ];
      RunAtLoad = true;
    };
  };
}
