{ lib, pkgs, ... }:
let
  yabai = lib.getExe pkgs.yabai;

  # launchd経由ではPATHにyabaiがないため絶対パスで呼ぶ
  yabairc = pkgs.writeShellScript "yabairc" ''
    ${yabai} -m config layout float
    ${yabai} -m config mouse_modifier fn
    ${yabai} -m config focus_follows_mouse autofocus
    # スリープ復帰後にautofocusが切れることがあるため再設定 (asmvik/yabai#2783)
    ${yabai} -m signal --add event=system_woke action='${yabai} -m config focus_follows_mouse autofocus'
  '';
in
{
  # yabai - マウスオーバーでのフォーカス移動(autofocus)専用
  # ウィンドウ配置とキーバインドはrectangle.nixで管理（skhdは導入しない）
  # 要: システム設定でyabaiにアクセシビリティ権限を付与（yabai更新後は再付与が必要な場合あり）
  # autofocusが切れたら: yabai -m config focus_follows_mouse autofocus

  home.packages = [ pkgs.yabai ];

  launchd.agents.yabai = {
    enable = true;
    config = {
      ProgramArguments = [
        yabai
        "-c"
        "${yabairc}"
      ];
      KeepAlive = true;
      RunAtLoad = true;
    };
  };
}
