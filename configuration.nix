{ config, pkgs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./applications.nix
  ];


  ##############################################################################
  # 1. BOOTLOADER, ZEN KERNEL & PERFORMANCE TUNING
  ##############################################################################
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      efi.canTouchEfiVariables = true;
    };

    # Zen Kernel: optimized for desktop responsiveness, gaming & low latency
    kernelPackages = pkgs.linuxPackages_zen;

    kernelParams = [
      "quiet"
      "loglevel=3"
      "nowatchdog"
      "nmi_watchdog=0"
      "nvidia-drm.modeset=1"
      "nvidia-drm.fbdev=1"
    ];

    kernel.sysctl = {
      "vm.swappiness" = 10;
      "vm.vfs_cache_pressure" = 50;
      "vm.dirty_ratio" = 10;
      "vm.dirty_background_ratio" = 5;
      "vm.max_map_count" = 16777216;
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";
    };
  };

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };


  ##############################################################################
  # 2. HARDWARE, NVIDIA GPU & POWER MANAGEMENT
  ##############################################################################

  services = {
    fstrim.enable = true;
    upower.enable = true;
    power-profiles-daemon.enable = true;
  };


  ##############################################################################
  # 3. NETWORKING, VPN & SECURITY
  ##############################################################################
  networking = {
    hostName = "TobSter";
    networkmanager.enable = true;
    firewall = {
      enable = true;
      checkReversePath = "loose";
      allowedTCPPorts = [ 22 ];
      allowedUDPPorts = [ 22 ];
      allowPing = true;
    };
  };

  services = {
    resolved.enable = true;
    tailscale.enable = true;
    mullvad-vpn.enable = true;
  };

  security = {
    polkit.enable = true;
    rtkit.enable = true;
  };


  ##############################################################################
  # 4. LOCALIZATION & KEYBOARD LAYOUT
  ##############################################################################
  time.timeZone = "Europe/Berlin";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "de_DE.UTF-8";
      LC_IDENTIFICATION = "de_DE.UTF-8";
      LC_MEASUREMENT = "de_DE.UTF-8";
      LC_MONETARY = "de_DE.UTF-8";
      LC_NAME = "de_DE.UTF-8";
      LC_NUMERIC = "de_DE.UTF-8";
      LC_PAPER = "de_DE.UTF-8";
      LC_TELEPHONE = "de_DE.UTF-8";
      LC_TIME = "de_DE.UTF-8";
    };
  };

  console.keyMap = "de";


  ##############################################################################
  # 5. WAYLAND COMPOSITOR (NIRI), LOGIN & AUDIO
  ##############################################################################
  programs = {
    niri.enable = true;
    xwayland.enable = true;
  };

  services = {
    greetd = {
      enable = true;
      settings.default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd niri-session";
        user = "greeter";
      };
    };

    xserver = {
      enable = false;
      xkb.layout = "de";
    };

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };


  ##############################################################################
  # 6. SYSTEM FONTS & FONTCONFIG
  ##############################################################################
  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      inter
      jetbrains-mono
      noto-fonts
      noto-fonts-color-emoji
      nerd-fonts.jetbrains-mono
    ];

    fontconfig = {
      enable = true;
      defaultFonts = {
        sansSerif = [ "Inter" "Noto Sans" ];
        serif = [ "Noto Serif" ];
        monospace = [ "JetBrainsMono Nerd Font" "JetBrains Mono" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };


  ##############################################################################
  # 7. USER ACCOUNT & NIX STORE SETTINGS
  ##############################################################################
  users.users.NixOS = {
    isNormalUser = true;
    description = "TobSter";
    shell = pkgs.fish;
    extraGroups = [ "audio" "networkmanager" "wheel" "video" "input" ];
  };

  programs.fish.enable = true;

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
      max-jobs = "auto";
      cores = 0;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  nixpkgs.config = {
    allowUnfree = true;
  };

  # DO NOT CHANGE: Defines initial NixOS installation state version
  system.stateVersion = "24.05";
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      powerManagement.finegrained = false;
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };

  services.xserver.videoDrivers = [ "amdgpu" "nvidia" ];
}
