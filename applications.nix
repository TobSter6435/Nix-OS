{ config, pkgs, lib, inputs, ... }:

{
  ##############################################################################
  # 1. GAMING, COMPATIBILITY & SYSTEM SERVICES
  ##############################################################################
  programs = {
    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
      gamescopeSession.enable = true;
    };

    gamemode.enable = true;

    appimage = {
      enable = true;
      binfmt = true;
    };

    # Dynamic linker support for unpatched binaries & VSCodium/uv/Rust downloads
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc
        zlib
        openssl
        glib
        freetype
        fontconfig
        libxkbcommon
        libGL
        vulkan-loader
      ];
    };
  };

  services.flatpak.enable = true;


  ##############################################################################
  # 2. SYSTEM PACKAGES (CLEAN & PURPOSEFUL)
  ##############################################################################
  environment.systemPackages = with pkgs; [
    # --- Wayland & Desktop Essentials ---
    fuzzel
    grim
    slurp
    wl-clipboard
    pavucontrol
    nautilus
    polkit_gnome
    xwayland-satellite

    # --- Custom Quickshell Stack (Ready for ~/.config/quickshell/shell.qml) ---
    (inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default.withModules [
      qt6.qtwayland
      qt6.qt5compat
      qt6.qtsvg
    ])
    qt6.qtdeclarative
    libnotify
    brightnessctl
    playerctl

    # --- Core Applications ---
    librewolf
    vesktop
    mullvad-vpn
    tailscale
    localsend
    obsidian
    libreoffice
    proton-pass
    jan

    # --- Gaming ---
    prismlauncher
    mangohud

    # --- Terminal & CLI Utilities ---
    kitty
    starship
    btop
    fastfetch
      swaybg
      kitty
    git
    steam-run

    # --- Development Toolchains & Editor ---
    vscodium
    rustc
    cargo
    rust-analyzer
    clippy
    rustfmt
    python3
    uv
    jdk
    gcc
    pkg-config
  ];


  ##############################################################################
  # 3. REPRODUCIBLE USER ENVIRONMENT (HOME MANAGER)
  ##############################################################################
  home-manager.users.NixOS = { pkgs, lib, ... }: {
    home.stateVersion = "25.05";

    # --- Default Applications & MIME Associations ---
    xdg = {
      enable = true;
      mimeApps = {
        enable = true;
        defaultApplications = {
          "text/html" = "librewolf.desktop";
          "x-scheme-handler/http" = "librewolf.desktop";
          "x-scheme-handler/https" = "librewolf.desktop";
          "x-scheme-handler/about" = "librewolf.desktop";
          "x-scheme-handler/unknown" = "librewolf.desktop";
          "application/pdf" = "librewolf.desktop";
          "inode/directory" = "org.gnome.Nautilus.desktop";
          "text/plain" = "codium.desktop";
        };
      };
    };

    # --- GTK & Dark Mode / Font Defaults (No GNOME Settings app needed) ---
    gtk = {
      enable = true;
      font = {
        name = "Inter";
        size = 11;
      };
      gtk4.theme = null;
      theme = {
        name = "Adwaita-dark";
        package = pkgs.gnome-themes-extra;
      };
      iconTheme = {
        name = "Adwaita";
        package = pkgs.adwaita-icon-theme;
      };
    };

    dconf.settings = {
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        font-name = "Inter 11";
        monospace-font-name = "JetBrainsMono Nerd Font 10";
        document-font-name = "Inter 11";
      };
    };

    # --- Session Variables ---
    home.sessionVariables = {
      BROWSER = "librewolf";
      EDITOR = "codium --wait";
      TERMINAL = "kitty";
      NIXOS_OZONE_WL = "1";
      JAVA_HOME = "${pkgs.jdk}";
      QML2_IMPORT_PATH = "${pkgs.qt6.qt5compat}/lib/qt-6/qml:${pkgs.qt6.qtsvg}/lib/qt-6/qml";
    };


    ############################################################################
    # 4. CUSTOM QUICKSHELL SCAFFOLDING & SYSTEMD SERVICE
    ############################################################################
    systemd.user.services.quickshell = {
      Unit = {
        Description = "Custom Quickshell Desktop Shell";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/quickshell";
        Restart = "on-failure";
        RestartSec = "2s";
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };

    home.activation.ensureQuickshellConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p "$HOME/.config/quickshell"
      if [ ! -f "$HOME/.config/quickshell/shell.qml" ]; then
        cat << 'EOF' > "$HOME/.config/quickshell/shell.qml"
      import Quickshell
      import Quickshell.Wayland
      import QtQuick

      ShellRoot {
        PanelWindow {
          anchors {
            top: true
            left: true
            right: true
          }
          implicitHeight: 32
          color: "#1e1e2e"

          Text {
            anchors.centerIn: parent
            text: "TobSter Quickshell — edit ~/.config/quickshell/shell.qml"
            color: "#cdd6f4"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
          }
        }
      }
      EOF
      fi
    '';


    ############################################################################
    # 5. TERMINAL, SHELL & OPENCLAW SERVICE
    ############################################################################
    programs.kitty = {
      enable = false;
      font = {
        name = "JetBrainsMono Nerd Font";
        size = 11;
      };
      settings = {
        confirm_os_window_close = 0;
        background_opacity = "0.95";
      };
    };

    programs.starship = {
      enable = true;
      enableFishIntegration = true;
    };

    programs.fish = {
      enable = true;
      shellAliases = {
        rebuild = "sudo nixos-rebuild switch --flake /etc/nixos#TobSter";
        update = "sudo nix flake update --flake /etc/nixos && sudo nixos-rebuild switch --flake /etc/nixos#TobSter";
        clean = "sudo nix-collect-garbage -d";
      };
    };

    home.activation.ensureOpenclawConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p "$HOME/." "$HOME/.config/"
      if [ ! -f "$HOME/./.json" ]; then
        cat << 'EOF' > "$HOME/./.json"
      {
        "gateway": {
          "mode": "local",
          "port": 3000
        },
        "models": {
          "providers": {
            "openrouter": {
              "baseUrl": "https://openrouter.ai/api/v1",
              "api": "openai-completions",
              "apiKey": "''${OPENROUTER_API_KEY}",
              "models": [
                { "id": "qwen/qwen3-coder-next", "name": "Qwen3 Coder Next" },
                { "id": "qwen/qwen3-coder:free", "name": "Qwen3 Coder (Free)" }
              ]
            }
          }
        },
        "agents": {
          "defaults": {
            "model": {
              "primary": "openrouter/qwen/qwen3-coder-next"
            }
          }
        }
      }
      EOF
        chmod 600 "$HOME/./.json"
      fi
    '';
  };
}
