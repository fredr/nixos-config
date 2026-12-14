{
  config,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./firefox.nix
    ./chrome.nix
    ./mime.nix
    ./sway
    ./git.nix
    ./alacritty.nix
    ./neovim
    ./zsh.nix
    ./gcloud.nix
    ./kanshi.nix
    ./zed.nix
    ./herdr.nix
  ];

  home.username = "fredr";
  home.homeDirectory = "/home/fredr";

  home.sessionVariables = {
    # Read by Electron/Chromium apps (zed, obsidian, slack, discord, chrome).
    NIXOS_OZONE_WL = "1";

    # gnome-keyring's SSH agent socket. Here rather than in sway's wrapper so
    # uwsm's env preloader picks it up for user services too.
    SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/gcr/ssh";
  };

  home.packages = with pkgs; [
    ripgrep
    jq
    yq-go
    eza
    fzf
    bat
    cue
    llm
    killall
    unstable.antigravity-cli
    mypkgs.claude-code
    inputs.delta.packages.${pkgs.stdenv.hostPlatform.system}.delta
    nitch
    dysk

    which
    tree
    btop
    lsof
    file
    perf
    usbutils
    whois

    slack
    discord

    grim
    slurp
    kalker
    graphviz

    font-awesome
    powerline-fonts
    powerline-symbols
    nerd-fonts.symbols-only
    nerd-fonts.jetbrains-mono

    kubectl
    kubectx
    dive
    websocat
    dig
    cloudflared
    podman-compose
    (runCommand "podman-docker-compose-compat" { } ''
      mkdir -p $out/bin
      ln -s ${pkgs.podman-compose}/bin/podman-compose $out/bin/docker-compose
    '')
    podman-desktop
    podman-tui
    overmind
    pgcli
    buf
    dust
    grpcurl
    bubblewrap
    libsecret

    openssl
    gnumake
    pkg-config
    protobuf
    cmake
    nasm
    gcc
    llvm
    rustup
    sccache
    mold
    go_1_27
    bun
    nodejs_22
    pnpm
    yarn
    mypkgs.vercel
    python3
    typescript
    zig
    musl
    musl.dev
    gdb
    lldb
    delve
    uv

    drm_info

    gimp
    obsidian
    mypkgs.paper-desktop
    pavucontrol
    obs-studio
    mplayer
    spotify

    mypkgs.mirror

    wlr-randr
    file-roller
    (pkgs.writeShellApplication {
      name = "ns";
      runtimeInputs = with pkgs; [
        fzf
        nix-search-tv
      ];
      excludeShellChecks = [ "SC2016" ];
      text = builtins.readFile "${pkgs.nix-search-tv.src}/nixpkgs.sh";
    })
  ];

  # Claude Code writes to settings.json at runtime (/effort, /model, ...), so it
  # can't be a read-only store symlink. Instead merge the managed keys into the
  # existing file on activation.
  home.activation.claudeSettings =
    let
      managed = pkgs.writeText "claude-managed.json" (
        builtins.toJSON {
          permissions = {
            defaultMode = "default";
            allow = [ "Read" ];
          };
          enabledPlugins = {
            "gopls-lsp@claude-plugins-official" = true;
            "rust-analyzer-lsp@claude-plugins-official" = true;
          };
        }
      );
    in
    config.lib.dag.entryAfter [ "linkGeneration" ] ''
      settings="$HOME/.claude/settings.json"
      run mkdir -p "$HOME/.claude"
      existing='{}'
      if [ -e "$settings" ]; then
        existing="$(cat "$settings")"
      fi
      # Replace a leftover store symlink with a regular file
      [ -L "$settings" ] && run rm "$settings"
      # jq's * replaces arrays, which would drop permissions approved at runtime
      merged="$(echo "$existing" | ${pkgs.jq}/bin/jq -S --slurpfile m ${managed} '
        . as $e | ($e * $m[0])
        | .permissions.allow = (($e.permissions.allow // []) + $m[0].permissions.allow | unique)
      ')"
      if [ -z "''${DRY_RUN:-}" ]; then
        echo "$merged" > "$settings"
      fi
    '';

  # agy's terminal sandbox only mounts FHS paths, so on NixOS it can't even
  # re-exec itself (its ELF interpreter lives in the store). read_file grants
  # are bind-mounted read-only into the sandbox. agy writes settings.json at
  # runtime too, so merge rather than symlink.
  # https://github.com/google-antigravity/antigravity-cli/issues/1753
  home.activation.antigravitySettings =
    let
      allow = builtins.toJSON [
        "read_file(/nix/store)"
        "read_file(/run/current-system)"
      ];
    in
    config.lib.dag.entryAfter [ "linkGeneration" ] ''
      settings="$HOME/.gemini/antigravity-cli/settings.json"
      run mkdir -p "$(dirname "$settings")"
      existing='{}'
      if [ -e "$settings" ]; then
        existing="$(cat "$settings")"
      fi
      merged="$(echo "$existing" | ${pkgs.jq}/bin/jq --argjson a '${allow}' '
        .permissions.allow = ((.permissions.allow // []) + $a | unique)
      ')"
      if [ -z "''${DRY_RUN:-}" ]; then
        echo "$merged" > "$settings"
      fi
    '';

  # sccache caches compiled dependencies across checkouts, so a fresh worktree
  # doesn't rebuild them all. mold replaces rustc's default rust-lld for the
  # native target only; cross builds (zigbuild, musl) keep their own linkers.
  home.file.".cargo/config.toml".text = ''
    [build]
    rustc-wrapper = "${pkgs.sccache}/bin/sccache"

    [target.x86_64-unknown-linux-gnu]
    rustflags = [
      "-C", "linker-features=-lld",
      "-C", "link-arg=-fuse-ld=mold",
      "-C", "link-arg=-B${pkgs.mold}/bin",
    ]
  '';

  # The default 10 GiB is too small for several worktrees' dev, test and
  # release dependencies.
  xdg.configFile."sccache/config".text = ''
    [cache.disk]
    size = 53687091200 # 50 GiB
  '';

  xdg.configFile."containers/registries.conf".text = ''
    unqualified-search-registries = ["docker.io"]
  '';

  xdg.configFile."dive/config.yaml".text = ''
    container-engine: podman
    source: podman
  '';

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  programs.atuin.enable = true;
  programs.atuin.settings = {
    filter_mode = "session";
    search_mode = "fulltext";
    style = "compact";
    show_preview = true;
    enter_accept = false;
  };

  programs.gh = {
    enable = true;
    settings.git_protocol = "ssh";
    settings.editor = "nvim";
  };

  programs.zathura.enable = true;

  programs.tmux.enable = true;

  fonts.fontconfig.enable = true;

  gtk = {
    enable = true;

    theme = {
      name = "catppuccin-mocha-blue-standard";
      package = pkgs.catppuccin-gtk.override {
        accents = [ "blue" ];
        variant = "mocha";
      };
    };

    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.catppuccin-papirus-folders.override {
        flavor = "mocha";
        accent = "blue";
      };
    };

    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };

    gtk4 = {
      theme = config.gtk.theme;
      extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
    };
  };

  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  home.stateVersion = "26.05";

  # Home manager manages home manager
  programs.home-manager.enable = true;
}
