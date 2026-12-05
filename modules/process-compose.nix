{ pkgs, ... }:
{
  home.packages = [ pkgs.process-compose ];

  xdg.configFile."process-compose/theme.yaml".source = ./process-compose-theme.yaml;

  # ファイル定義のテーマは名前が "Custom Style" に固定される。theme.yaml の name は読まれない。
  xdg.configFile."process-compose/settings.yaml".text = ''
    theme: "Custom Style"
  '';
}
