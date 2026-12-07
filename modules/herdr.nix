{ config, lib, ... }:
let
  cfg = config.nixHome;
in
{
  options.nixHome.checkout = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = ''
      この flake を clone した作業ツリーの絶対パス。
      null なら herdr の config.toml を管理しない。
    '';
  };

  # herdr は config.toml を自分でも書き換える（初回の onboarding、reset-keys など）。
  # ストアの読み取り専用ファイルにすると書き込みが壊れるので、作業ツリーへ直接 symlink する。
  # 中身の編集は switch 不要で、`herdr server reload-config` で反映される。
  config = lib.mkIf (cfg.checkout != null) {
    xdg.configFile."herdr/config.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${cfg.checkout}/modules/herdr-config.toml";
  };
}
