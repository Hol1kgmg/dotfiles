{ lib, ... }:

{
  xdg.configFile."rex" = {
    source = ./configs/rex;
    # Rex は設定ファイルの変更を監視しないため、変更時に再読み込みする
    # サーバー停止中は次回起動時に読まれるので、起動も失敗扱いもしない
    onChange = ''
      if [ -x /opt/homebrew/bin/rex ]; then
        /opt/homebrew/bin/rex config reload --autostart=false || echo "Rex config reload failed or server not running"
      fi
    '';
  };

  # スキル本体は rex に同梱されるため、ファイルは管理せず setup(冪等)だけ実行する
  home.activation.rexAgentSkill = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -x /opt/homebrew/bin/rex ]; then
      $DRY_RUN_CMD /opt/homebrew/bin/rex skill setup || echo "Rex skill setup failed"
    fi
  '';

  # rns: 新しい Rex セッションを作って移動し、そこで cdi → 移動先のディレクトリ名をセッション名にする
  # セッション切替(rex do)には Rex.app の Settings > General > Remote Control をオンにする必要がある
  programs.zsh.initContent = lib.mkAfter ''
    _rns_pick() { cdi "$@" && rex session rename "''${PWD:t}" >/dev/null }
    rns() {
      local id; id=$(rex new) || return
      rex do session.select session_id="$id"
      rex send -s "$id" "_rns_pick ''${(q)*}"$'\n'
    }
  '';
}
