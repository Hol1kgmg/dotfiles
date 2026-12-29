{ pkgs, ... }:

{
  imports = [
    ./zsh
    ./oh-my-posh.nix
    # ./starship.nix

    ./fzf.nix
  ];

  # シェル関連のCLIツール
  home.packages = with pkgs; [
    tree
    btop
    witr # プロセスの実行理由を調べる
    mole-cleaner # macOSクリーンアップツール（mo コマンド）
  ];

  xdg.configFile."btop/btop.conf".source = ./configs/btop/btop.conf;
  xdg.configFile."localhost-top/config.json".source = ./configs/localhost-top/config.json;
  # XDG_CONFIG_HOME 未設定の macOS では ~/.config を参照しないため home.file を使う
  home.file."Library/Application Support/lazygit/config.yml" = {
    source = ./configs/lazygit/config.yml;
    force = true;
  };
}
