# TODO: Maybe move this to nixos-configs repo? Single source of truth for all "infra" then :)
{
  description = "My Darwin system flake";

  inputs = {
    # Using releases to try and be more stable, overriding only if necessary.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    # Used sparingly for newer versions of packages.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-rosetta-builder = {
      url = "github:cpick/nix-rosetta-builder";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, nixpkgs-unstable, nix-rosetta-builder }:
  let
    configuration = { pkgs, nixpkgs-unstable, lib,  ... }:
      let
	pkgs-unstable = nixpkgs-unstable.legacyPackages.${pkgs.system};
      in
    {
      nixpkgs.config.allowUnfree = true; # Sadly eventually had to
      # List packages installed in system profile. To search by name, run:
      # $ nix-env -qaP | grep wget
      environment.systemPackages =
        with pkgs; [
	  # essentials
	  git # apple provided is older
	  # personal productivity
	  neovim
	  ripgrep
	  fd
	  fzf
	  jq
	  gh # required by octo.nvim
	  gh-stack # trying out the public preview situation
	  shellcheck
	  delta # trying it out for git diffs
	  git-absorb
	  # For dotfile management, finally went with an automated tool, even though it's not 100% because it kinda depends on the host as well...
	  # But at least it's easy...
	  stow

	  # NOTE: Might not be necessary yet so not doing it for now - but leaving it easily available if needed!
	  # I'm tired of macOS specific shenanigans with coreutils (e.g. `ls` flags being different) - so just grab the OG ones!!!
	  # Copied from https://discourse.nixos.org/t/darwin-experience-comapred-to-nixos/25389/2
	  # bzip2 coreutils-full curl
	  # diffutils file findutils
	  # gawk gnugrep gnused
	  # gnutar gzip less man
	  # netcat openssh rsync
	  # inetutils tree unzip watch

	  # window management? Taking a latest-er version for "config-version = 2"
	  pkgs-unstable.aerospace

	  qemu # In general useful for a bunch of emulation things!

	  # other
	  obsidian
	  # Trying this out for presentations instead of Remark, so far so good
	  pkgs-unstable.presenterm
	  # # Needed for mermaid diagrams in presenterm (also needs Chromium but nixpkgs doesn't have it for Darwin so using homebrew below sadly...)
	  # mermaid-cli
	  ## terminal
	  # unstable wezterm reduced crashes and seems otherwise fine - so leaving it in unstable for now.
	  pkgs-unstable.wezterm
	  tmux
	  # organization
	  timewarrior # Need to think of a way to sync this (maybe? maybe not? mostly relevant for work probably tbh)
	  taskwarrior3
	  tasksh # might not need it, but trying it
	  # TODO: Make taskopen work in nix-darwin :( using it via homebrew for now
	  # taskopen # useful for extended notes. Let's see how it plays with the Obsidian plugin

	  # Gets tasks into Taskwarrior from e.g. Linear, GitHub
	  (with pkgs.python314Packages; bugwarrior.override {
		taskw = (pkgs.python314Packages.taskw.overridePythonAttrs {
		  postPatch = ''
		    substituteInPlace taskw/warrior.py \
		      --replace '@@taskwarrior@@' '${pkgs.taskwarrior3}'
		  '';
		  buildInputs = [ pkgs.taskwarrior3 ];
		  ## Claude (unverified but seems likely)
		  # The test suite (taskw/test/test_datas.py) creates empty
		  # *.data files and invokes task against them, and
		  # test_warrior.py asserts on fields like parent for recurring
		  # tasks — all of which are taskwarrior 2 assumptions that
		  # break under taskwarrior 3's taskchampion.sqlite3 storage
		  # model.
		  doCheck = false;
		});
	  })

	  ## company tools
	  wireguard-tools
	  awscli2
	  # tunnelto # Throws `Control error: WebSocketError(Io(Custom { kind: UnexpectedEof, error: "tls handshake eof" })).`

	  # Programming deps/LSPs/etc
	  ## for neovim, nvim-treesitter now requires it after their new release for nvim 0.12+
	  tree-sitter
	  ## for Rust
	  rustup # accidentally installed from the script, but should use the nix one instead...
	  # cargo etc, installed via rustup directly for now
	  cargo-nextest # trying it out, useful for running tests quickly

	  # Lua LSP
	  lua-language-server
	  # Nix LSP
	  nil
	  # Terraform LSP
	  terraform-ls
	  # jsonnet LSP from grafana
	  jsonnet-language-server

	  # node-related for LSP
	  # for vscode-eslint-language-server, vscode-json-language-server
	  vscode-langservers-extracted
          typescript-language-server
	  # typescript # tsserver is actually here? # Nope, this simply provides a global TS which is useful but also misleading.
	  tailwindcss-language-server
	  svelte-language-server
	  emmet-language-server
        ];

      programs.direnv.enable = true;

      fonts.packages = with pkgs; [
	nerd-fonts.hack
	nerd-fonts.comic-shanns-mono
	nerd-fonts.commit-mono
	# Extra characters via this font, just to display more characters. No longer needed to fix crashing, thankfully!
	noto-fonts-cjk-sans
      ];

      environment.variables = {
	EDITOR = "nvim";
      };

      # Homebrew needs to be installed directly, sadly
      homebrew.enable = true;
      homebrew.casks = [
        {
	  name = "middleclick";
	  args = { no_quarantine = true; };
	}
	"rectangle"
	"alt-tab"
	# TODO: Try out spotifyd instead
	"spotify"
	"tableplus" # Seems to also manage updates by itself, not sure how this works also because of licenses and stuff.
	"raycast"
	"slack" # previously directly downloaded from website, check for conflicts
	"parallels"
	"fly" # Because we need to have r/w for the binary since it needs to match the version in our concourse instance
	# "chromium" # Sadly needed for mermaid-cli and it isn't in Darwin nixpkgs...
	"krita" # Easiest "known good" software for the drawing shenanigans with the tablet :D
      ];
      homebrew.taps = [
	# "tunneltodev/tap" # Seems to be "unstrusted" now - just removing whatever, I don't think I'm using it often anyway...
      ];
      homebrew.brews = [
	"mingw-w64" # For rust cross compilation to windows...
	# "tunneltodev/tap/tunnelto" # ngrok-like, broken on nixpkgs at the moment
	# taskopen is currently not working on nixpkgs for nix-darwin, despite being available in homebrew.
	{
	  name = "taskopen";
	  # For some silly reason, it lists "task" as a dependency, but it's actually a separate binary, so we skip that since we install "task" via nix
	  args = [ "ignore-dependencies" ];
	}
	# Needed for `presenterm` PDF exporting - sadly also broken on nixpkgs at the moment, and this is easier than python deps...
	"weasyprint"
      ];
      # Uninstall formulae not in this conf. This is the source of truth.
      # TODO: Consider using 'zap' instead.
      homebrew.onActivation.cleanup = "uninstall";

      system.defaults = {
	dock = {
	  autohide = true;
	  show-recents = false;
	  mru-spaces = false;
	  orientation = "bottom";
	};
        finder.AppleShowAllExtensions = true;
	# https://nix-darwin.github.io/nix-darwin/manual/index.html#opt-system.defaults.WindowManager.AppWindowGroupingBehavior
	# I think this fixes switching windows with 3-finger Mission Control - all windows are no longer focused when switching.
	# false means "One at a time"
	WindowManager.AppWindowGroupingBehavior = false;

	# Aka: "Displays have separate Spaces"
	# Not recommended by Aerospace: https://nikitabobko.github.io/AeroSpace/guide#emulation-of-virtual-workspaces
	spaces.spans-displays = true;

	# Trying to make Control Center/Menu Bar less terrible (also idk why but this kept getting reset when set in UI)
	# Hide Bluetooth, Now Playing & WiFi in menubar - they're in control center...
	controlcenter.Bluetooth = false;
	controlcenter.NowPlaying = false;
	# TODO: WiFi... not yet in nix-darwin opts...

	NSGlobalDomain.NSWindowShouldDragOnGesture = true;
	# "Make it fast"
	NSGlobalDomain.NSAutomaticWindowAnimationsEnabled = false;
      };
      system.keyboard = {
	enableKeyMapping = true;
        remapCapsLockToControl = true;
	nonUS.remapTilde = true;
      };
      security.pam.services.sudo_local.touchIdAuth = true;
      # Make touchId sudo work inside tmux, surviving "re-logins" :)
      # https://github.com/nix-darwin/nix-darwin/issues/985
      # Note: Might cause some issues with SSH? (https://github.com/nix-darwin/nix-darwin/pull/1344#issuecomment-2738164190)
      security.pam.services.sudo_local.reattach = true;

      # nix.package = pkgs.nix;
      # Make old commands work, references:
      # https://discourse.nixos.org/t/how-to-resolve-nixpkgs-was-not-found-error-without-channels/47258
      # https://github.com/NixOS/nix/issues/2982
      nix.settings.nix-path = "nixpkgs=flake:nixpkgs";
      nix.gc = {

	automatic = true;
	# interval = { Weekday = 0; Hour = 0; Minute = 0; };
	# options = "--delete-older-than 30d"; # TODO: Decide
      };
      nix.optimise = {
	automatic = true;
	# interval = { Weekday = 0; Hour = 0; Minute = 0; };
      };

      # Necessary for using flakes on this system.
      nix.settings.experimental-features = "nix-command flakes";

      nix.settings.trusted-users = [
	"root"
	"migueld"
	# Supposedly needed for linux-builder: https://nixcademy.com/posts/macos-linux-builder/#%EF%B8%8F-the-nix-darwin-option
	# (seems harmless anyway, just adds the @admin group and "@admin means all users in the wheel group")
	"@admin"
      ];
      # NOTE: Only does same arch ootb, moved to `nix-rosetta-builder` below # Apparently just does same arch... so only really linux ARM :/ (still good for RPis or whatever but doesn't help me with the current deployments...)
      nix.linux-builder = {
	# Re-enabling it since apparently Rosetta 2 is now broken?? (Error: "unhandled auxillary vector type 29" is an incompat issue with newer glibc (2.39+) as per Claude)
	# Alternatively it might "just" be a matter of updating the actual underlying OS... - https://github.com/apple/container/issues/1142#issuecomment-3910578497 :/ I'm still on Sequoia but Tahoe apparently is fine (?) ugh...
	enable = true;
	ephemeral = true; # Enable just for the first couple of runs, then disable after it's working (as per blogpost recommendations). We want to cache the nix store stuff and I don't care about the runner getting full (especially if it can `gc` itself anyway (?))
	# TODO: AAAA FIXME!!!! ERROR WARN: 
	systems = [ "aarch64-linux" ];
	# INFO: No longer needed since we now get the `nix-rosetta-builder`. Just leaving the default stuff above for ref so we can uncomment/re-enable if needed for another fresh setup later.
	config.virtualisation = {
	  # Defaults are supposedly 1 core, 3GB RAM and 20GB disk. Let's beef it up!
	  # See also: https://nixcademy.com/posts/macos-linux-builder/#%EF%B8%8F-improving-the-linux-builder-setup
	  cores = 6;
	  darwin-builder = {
	    diskSize = 40 * 1024;
	    memorySize = 8 * 1024;
	  };
	};
      };
      # https://github.com/cpick/nix-rosetta-builder seems to be better. Just requires the above for bootstrapping initially
      nix-rosetta-builder = {
	enable = true;
	# default: 8
	cores = 10;
	# default: 100GiB
	diskSize = "110GiB";
	# default: 6GiB
	memory = "8GiB";
	# Because of this, I'm comfortable beefing up the resources above >:)
	onDemand = true;
	onDemandLingerMinutes = 61;
      };

	  # TODO: Add some activation script to re-symlink stuff (?)

      # As per the error instructions, specifying the primary user
      # TODO: Move the relevant configurations to the user scope so that this is no longer an issue.
      system.primaryUser = "migueld";

      # Create /etc/zshrc that loads the nix-darwin environment.
      programs.zsh.enable = true;  # default shell on catalina
      # programs.fish.enable = true;

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 5;

      # The platform the configuration will be used on.
	  # THIS IS IMPORTANT -> don't forget about it!
      nixpkgs.hostPlatform = "aarch64-darwin";
    };
    config-modules = [
      nix-rosetta-builder.darwinModules.default
      configuration
    ];
  in
  {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#Miguels-MacBook-Pro
    darwinConfigurations."Miguels-MacBook-Pro" = nix-darwin.lib.darwinSystem {
      modules = config-modules;
      specialArgs = { inherit nixpkgs-unstable; };
    };

    # New mbp has a different hostname and nix-darwin gets confused lol
    darwinConfigurations."MBP-migueld" = nix-darwin.lib.darwinSystem {
      modules = config-modules;
      specialArgs = { inherit nixpkgs-unstable; };
    };

    # Expose the package set, including overlays, for convenience.
    darwinPackages = self.darwinConfigurations."MBP-migueld".pkgs;
  };
}
