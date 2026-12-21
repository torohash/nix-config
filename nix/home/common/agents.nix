# AIエージェントの設定。
# 一度すべて外し、残す価値のあるものだけを配置する。
{ config, pkgs, lib, ... }:
let
  skillsRoot = ../../../dotfiles/agents/skills;
  bundledSkillSources = lib.mapAttrs (name: _: skillsRoot + "/${name}") (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillsRoot)
  );
  # 別リポジトリに実体を持つグローバルスキルは mkOutOfStoreSymlink で参照する。
  externalSkillSources = {
    "task-manager" =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dev/ai-secretary/.agent/skills/task-manager";
  };
  globalSkillSources = bundledSkillSources // externalSkillSources;
  # skillsディレクトリ自体はOmarchyや各ツールも書き込むため置換せず、
  # 個別のスキル単位でsymlinkを配置する。
  skillTargetDirs = [
    ".agents/skills"
    ".claude/skills"
    ".gemini/config/skills"
    ".codex/skills"
    ".pi/agent/skills"
    ".hermes/skills"
  ];
  globalSkillFiles = builtins.listToAttrs (
    lib.concatMap (
      name:
      map (dir: {
        name = "${dir}/${name}";
        value = {
          source = globalSkillSources.${name};
          force = true;
        };
      }) skillTargetDirs
    ) (builtins.attrNames globalSkillSources)
  );
in
{
  home.file = {
    # Claude Codeのグローバル指示(コミットの署名・特権コマンドの実行方法)を配置する。
    # settings.jsonはOmarchyとClaude Code自身も書くため、ここでは扱わない。
    ".claude/CLAUDE.md" = {
      source = ../../../dotfiles/claude/CLAUDE.md;
      force = true;
    };

    # Antigravity CLI(agy)のグローバル指示を配置する。中身はCLAUDE.mdと同じ決まり。
    # ~/.gemini/のほかのファイル(認証・設定)はagy自身が書くため、ここでは扱わない。
    ".gemini/GEMINI.md" = {
      source = ../../../dotfiles/gemini/GEMINI.md;
      force = true;
    };

    # Piモデルの長いコンテキストを有効にする設定を配置する。
    ".pi/agent/models.json" = {
      source = ../../../dotfiles/pi/models.json;
      force = true;
    };

    # Pi Web Accessの検索順序と切り替え条件を配置する。
    ".pi/web-search.json" = {
      source = ../../../dotfiles/pi/web-search.json;
      force = true;
    };

    # Pi-fffのホームディレクトリ索引警告を抑制する。
    # Pi自身はこのファイルを書き換えないため、静的にsymlink配置する。
    ".pi/agent/pi-fff.json" = {
      source = ../../../dotfiles/pi/pi-fff.json;
      force = true;
    };
  }
  // globalSkillFiles;

  # Piが更新する設定を残したまま、自動圧縮の余白だけを設定する。
  # packageはPi自身の `pi install` で管理する (docs/pi-packages.md)。
  home.activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings_dir="$HOME/.pi/agent"
    settings_file="$settings_dir/settings.json"
    ${pkgs.coreutils}/bin/mkdir -p "$settings_dir"
    tmp_file="$(${pkgs.coreutils}/bin/mktemp "$settings_file.XXXXXX")"
    trap '${pkgs.coreutils}/bin/rm -f "$tmp_file"' EXIT

    if [ -f "$settings_file" ]; then
      ${pkgs.jq}/bin/jq \
        '.compaction = ((.compaction // {}) + {"enabled": true, "reserveTokens": 150000})' \
        "$settings_file" > "$tmp_file"
    else
      ${pkgs.jq}/bin/jq \
        --null-input \
        '{
          "compaction": {
            "enabled": true,
            "reserveTokens": 150000
          }
        }' > "$tmp_file"
    fi

    ${pkgs.coreutils}/bin/chmod 0644 "$tmp_file"
    ${pkgs.coreutils}/bin/mv "$tmp_file" "$settings_file"
    trap - EXIT
  '';
}
