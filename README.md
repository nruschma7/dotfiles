# dotfiles

> **Personal use only.** This repository is my own dotfiles setup. It is built
> for my machines and my habits, and it may lack professionalism: expect
> hardcoded values, rough edges, missing documentation and opinionated choices.
> Feel free to look around or borrow ideas, but use it at your own risk and don't
> expect support.

Declarative dotfiles managed with [Nix](https://nixos.org) flakes and
[Home Manager](https://github.com/nix-community/home-manager).

## Hosts

| Name      | System                     | Shell |
|-----------|----------------------------|-------|
| `cachyos` | CachyOS (x86_64-linux)     | fish  |
| `macos`   | macOS (aarch64-darwin)     | zsh   |
| `wsl`     | WSL, work environment      | bash  |

## What's included

- **Neovim** with all dependencies for [LazyVim](https://www.lazyvim.org)
  (compiler, ripgrep, fd, lazygit, Nerd Font, ...). The Neovim config itself
  lives in a separate writable Git repository. Clone it with `make nvim-setup`
  and update it explicitly with `make nvim-update`.
- **tmux** with plugins pinned through Nixpkgs, started automatically in
  interactive shells (set `NO_TMUX=1` to skip it).
- **Haskell development shell** with GHC, Haskell Language Server, Cabal, and
  Stack from the locked Nixpkgs.
- **text-slides** built from pinned source as a Nix package, with its custom
  `language-java` dependency. It is not compiled during activation.
- **.NET SDK** (latest stable).
- **Shell setup** per host (fish, zsh or bash).

## Layout

```
.
├── Makefile          # shortcuts for the common commands
├── setup.sh          # installs Nix on a fresh machine
├── flake.nix         # inputs, packages, Haskell shell, and host configurations
├── home.nix          # configuration shared by all hosts
├── pkgs/
│   └── text-slides.nix
├── hosts/            # host-specific parts (currently: which shell)
│   ├── cachyos.nix
│   ├── macos.nix
│   └── wsl.nix
└── modules/
    ├── dotnet.nix
    ├── neovim.nix
    ├── tmux.nix
    └── shells/       # fish.nix, zsh.nix, bash.nix
```

## Usage

Requires Nix with flakes enabled (`experimental-features = nix-command flakes`).
On a fresh machine, `setup.sh` takes care of installing Nix (see below).

```bash
make              # list all targets
make switch       # build and activate the config for the current host
make build        # build only, don't activate
make update       # update all flake inputs
make update-nixpkgs
make nvim-setup   # clone the separate Neovim config once
make nvim-update  # update that config only when requested
make test         # check the currently activated modules without switching
make test-container # activate and check in disposable Ubuntu instead
make generations  # list Home Manager generations
make gc           # remove old generations and unused store paths
```

The host is detected automatically (macOS, WSL, otherwise CachyOS). Override it
with `make switch HOST=wsl`.

### First setup on a new machine

1. Clone this repository anywhere you like.
2. Run `./setup.sh` to install Nix. Open a new shell afterwards so that `nix`
   is in your `PATH`.
3. Make sure flakes are enabled (`experimental-features = nix-command flakes`),
   in case `setup.sh` didn't already do that.
4. Check `username` and `homeDirectory` for the host in `flake.nix`.
5. If you do not already have a Neovim config, run `make nvim-setup`.
6. Run `make switch`. Existing files that Home Manager wants to manage are
   renamed with a `.backup` suffix.

### Develop Haskell projects

From your Haskell project directory, enter the toolchain with:

```bash
nix develop /absolute/path/to/dotfiles
nvim .
```

GHC and HLS come from the same `haskell.packages.ghc910` package set in
`flake.nix`. Stack uses that GHC and cannot download another compiler.
Stack still manages the project's Haskell dependencies.

Choose a Stack snapshot whose GHC version matches `ghc --numeric-version`,
including the patch version. A mismatched snapshot must be updated deliberately,
or used with a different Nixpkgs pin. The shell does not override its compiler.
When updating Nixpkgs, check the compiler version before updating project snapshots.

Home Manager enables direnv and nix-direnv for the configured shell. To load this
environment automatically in a project, put this line in its `.envrc`, then run
`direnv allow`:

```bash
use flake /absolute/path/to/dotfiles
```

Home Manager supplies `lua/plugins/nix-haskell.lua` for your LazyVim config.
It enables HLS from PATH, disables Mason installation for HLS, and makes Mason
append its binaries to PATH. Restart Neovim inside the environment after changing
its tools.

### Test without activating on your machine

With Docker and its Buildx plugin running, use:

```bash
make test-container
```

The image uses Ubuntu 24.04 and Nix 2.35.4, pinned by digest. It builds and
activates the WSL configuration as `ruschi` in a disposable build container.
The GHCup activation module runs there too. No host directory, Nix store, or
Docker socket is mounted. The final build step checks the installation without
network access. Nothing is activated on the host.

BuildKit caches the installation and reruns the checks on each invocation.
There is no image export or long-lived container. Local Docker build options,
such as proxy settings, can be passed through `DOCKER_BUILD_ARGS`.

The first build downloads the tools, including full TeX Live, and needs
substantial disk space and time. The installation check runs against the
installed tools. To test the fish configuration instead, use
`make test-container TEST_HOST=cachyos`.

To check an existing installation without switching or updating it, run:

```bash
make test
```

Set `HOST=wsl`, `HOST=cachyos`, or `HOST=macos` if automatic detection does not
match the installed configuration. A failed required check exits nonzero.
The check uses temporary files and does not activate or update the configuration.
It also typechecks Haskell through GHCup and the Nix development shell, checks
Stack's compiler selection and mismatch rejection, and renders text-slides HTML.
Enter `nix develop` once before the local check so its toolchain is cached.

This tests Home Manager activation, not the daemon installer in `setup.sh`.
The container uses a private, single-user Nix store because it does not run
systemd. It cannot verify macOS, Keynote, a desktop clipboard, or browser sandbox
support on your host. Ubuntu supplies GHCup's native libraries in the image.
Other hosts still need their platform's
[GHCup prerequisites](https://www.haskell.org/ghcup/install/reqs/).

### Use text-slides

`make switch` installs text-slides from the pinned Nix package. You can also run
it without activating Home Manager:

```bash
nix run .#text-slides -- --help
```

The package supplies Pandoc and pdftk. The shared TeX and Mermaid modules supply
the tools for PDF output and diagrams. Its build compiler is independent of your
Haskell projects.

Keynote export on macOS additionally needs Python with `appscript`. Put `pdfcrop`
and any optional export tools on PATH too. The package leaves Python selection
to your environment.

To update text-slides, change its revision and hash in `pkgs/text-slides.nix`.
Update the pinned `language-java` fork when upstream changes that dependency.
If the Cabal dependencies change, update `pkgs/text-slides-cabal.nix` too.

Old source checkouts and `~/.local/bin/text-slides` are left untouched. If your
shell still selects that old executable, move it aside and start a fresh login
shell. Home Manager rollbacks cover the new Nix-managed executable.

Mermaid uses Chrome's sandbox by default. On a host that cannot support it,
explicitly pass `mmdc -p /path/to/puppeteer.json` with the required `executablePath`
and `"args": ["--no-sandbox"]` in that JSON file.

## Notes

- Flakes only see files known to Git. Add new configuration files explicitly
  before building. Builds and switches never stage your changes.
- `make switch` uses the Home Manager CLI from this flake's lock file.
- tmux plugins update with `make update-nixpkgs`, not during activation.
- The Neovim config stays writable for LazyVim's `lazy-lock.json`. Home Manager
  manages only the Haskell integration file, not the cloned repository.
- `make nvim-setup` refuses to overwrite an existing Neovim directory.
- Use a Python virtual environment for project dependencies. The configuration
  no longer enables `pip`'s global `break-system-packages` override.