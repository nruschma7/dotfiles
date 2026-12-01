#!/usr/bin/env bash
set -Eeuo pipefail
module='ordinary user and activated session'
trap 'printf "FAIL %s at line %s\n" "$module" "$LINENO" >&2' ERR
pass() { printf 'PASS %s\n' "$module"; }
[[ $# == 1 ]] || { printf 'Usage: bash tests/check-install.sh {cachyos|wsl|macos}\n' >&2; exit 2; }
case "$1" in
  cachyos) shell=fish; shell_config="${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish" ;;
  wsl) shell=bash; shell_config="$HOME/.bashrc" ;;
  macos) shell=zsh; shell_config="$HOME/.zshrc" ;;
  *) printf 'FAIL unknown host %s\n' "$1" >&2; exit 2 ;;
esac
[[ $(id -u) != 0 ]]
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
profile="$HOME/.nix-profile"
[[ -r "$profile/etc/profile.d/hm-session-vars.sh" ]]
export NO_TMUX=1 PATH="$profile/bin:$PATH"
unset __HM_SESS_VARS_SOURCED
set +u
source "$profile/etc/profile.d/hm-session-vars.sh"
set -u
config="${XDG_CONFIG_HOME:-$HOME/.config}"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/check-install.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" XDG_DATA_HOME="$tmp/data"
export TMPDIR="$tmp"
export DOTNET_CLI_HOME="$tmp/dotnet" DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 PYTHONDONTWRITEBYTECODE=1
export CARGO_HOME="$tmp/cargo" STACK_ROOT="$tmp/stack" CABAL_DIR="$tmp/cabal"
export GHCUP_SKIP_UPDATE_CHECK=1
mkdir -p "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_DATA_HOME" "$tmp/slides-home"
module='activated Nix command provenance'
"$profile/bin/python3" - "$profile" "$shell" <<'PY'
import os, shutil, sys
for tool in ("cargo rustc dotnet python3 tmux starship pdflatex kpsewhich "
             "text-slides pandoc pdftk mmdc google-chrome nvim direnv").split() + sys.argv[2:]:
    path = shutil.which(tool)
    assert path and os.path.realpath(path).startswith("/nix/store/"), (tool, path)
    assert os.path.samefile(path, os.path.join(sys.argv[1], "bin", tool)), (tool, path)
PY
pass
cd "$tmp"
module=Rust
printf 'fn main() { println!("install-smoke"); }\n' > main.rs
cargo --version
rustc main.rs -o rust-smoke
[[ $(./rust-smoke) == install-smoke ]]
pass
module='.NET SDK 10'
sdks=$(dotnet --list-sdks)
[[ "$sdks" =~ (^|$'\n')10\. ]]
pass
module=Python
python3 -c 'import libtmux, pip; assert "/nix/store/" in libtmux.__file__; assert "/nix/store/" in pip.__file__'
pass
module=tmux
tmux -V
python3 - "$config/tmux/tmux.conf" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text()
plugins = set(re.findall(r"""/nix/store/[^\s'"]+\.tmux""", text))
assert len(plugins) >= 6, plugins
for path in plugins:
    assert pathlib.Path(path).is_file(), path
PY
pass
module=starship
[[ -s "$config/starship.toml" ]]
python3 -c 'import sys,tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$config/starship.toml"
starship --version
pass
module=TeX
pdflatex --version
[[ -f $(kpsewhich article.cls) && -f $(kpsewhich mylatexformat.ltx) ]]
pass
module=text-slides
printf '# Installation smoke\n\ninstall-smoke-content\n' > slides.md
HOME="$tmp/slides-home" text-slides --html --jobs 2 slides.md
python3 - "$tmp" <<'PY'
import pathlib, sys
assert any("install-smoke-content" in p.read_text() for p in pathlib.Path(sys.argv[1]).rglob("*.html"))
PY
pass
module=Mermaid
mmdc --version
[[ -x $(command -v google-chrome) ]]
pass
module='GHCup Haskell'
for tool in ghcup ghc cabal stack haskell-language-server-wrapper; do
  [[ $(command -v "$tool") == "$HOME/.ghcup/bin/$tool" ]]
done
for dir in "$HOME/.ghcup/bin" "$HOME/.cabal/bin" "$HOME/.local/bin"; do
  [[ ":$PATH:" == *":$dir:"* ]]
done
[[ $(ghc --numeric-version) == 9.10.3 ]]
ghcup --version
cabal --numeric-version
stack --numeric-version
printf 'module Main where\nmain :: IO ()\nmain = putStrLn "install-smoke"\n' > Main.hs
cat > check-hls.py <<'PY'
import os, subprocess
if hasattr(os, "sched_getaffinity"):
    os.sched_setaffinity(0, sorted(os.sched_getaffinity(0))[:2])
subprocess.run(["haskell-language-server-wrapper", "typecheck", "Main.hs", "-j", "2"],
               check=True, timeout=90)
PY
python3 check-hls.py
pass
module='Neovim wrapped tools and Haskell configuration'
export SMOKE_NVIM_CONFIG="$config/nvim/lua/plugins/nix-haskell.lua"
cat > "$tmp/nvim.lua" <<'LUA'
local ok, err = pcall(function()
  local plugins = dofile(vim.env.SMOKE_NVIM_CONFIG)
  assert(plugins[1].opts.PATH == "append")
  local hls = plugins[2].opts.servers.hls
  assert(hls.mason == false and hls.cmd[1] == "haskell-language-server-wrapper")
  for tool in ("git gcc make tree-sitter curl rg fd fzf lazygit unzip gzip tar wget node python3 luarocks lua-language-server magick gs tectonic"):gmatch("%S+") do
    local path = vim.fn.resolve(vim.fn.exepath(tool))
    assert(path:match("^/nix/store/"), tool .. " is not available from Nix: " .. path)
  end
end)
if not ok then io.stderr:write(tostring(err) .. "\n"); vim.cmd("cquit 1") end
vim.cmd("qa!")
LUA
PATH="$profile/bin" nvim --headless -u NONE -i NONE -n -l "$tmp/nvim.lua"
pass
module='Nerd Font'
python3 - "$profile/share/fonts" <<'PY'
import os, sys
assert any("JetBrains" in f and f.endswith((".ttf", ".otf"))
           for _, _, files in os.walk(sys.argv[1], followlinks=True) for f in files)
PY
pass
module='direnv and host shell'
direnv version
[[ -s "$config/direnv/lib/hm-nix-direnv.sh" ]]
python3 -c 'import os,sys; assert os.path.realpath(sys.argv[1]).startswith("/nix/store/")' "$config/direnv/lib/hm-nix-direnv.sh"
bash -n "$config/direnv/lib/hm-nix-direnv.sh"
"$shell" -n "$shell_config"
python3 - "$shell_config" "$shell" <<'PY'
import pathlib, subprocess, sys
path = pathlib.Path(sys.argv[1])
files = [path] if sys.argv[2] != "fish" else list(path.parent.rglob("*.fish"))
for file in files:
    subprocess.run([sys.argv[2], "-n", str(file)], check=True)
text = "\n".join(p.read_text() for p in files)
assert all(hook in text for hook in ("direnv", "starship", "NO_TMUX"))
PY
pass
module='Nix Haskell devShell'
python3 -c 'import subprocess,sys; subprocess.run(sys.argv[1:], check=True, timeout=240)' nix develop --offline --no-write-lock-file "$repo" --command bash -euc '
  for tool in ghc haskell-language-server-wrapper cabal stack; do
    [[ $(command -v "$tool") == /nix/store/* ]]
  done
  python3 check-hls.py
  printf "resolver: ghc-%s\npackages: []\n" "$(ghc --numeric-version)" > stack.yaml
  compiler=$(stack --stack-yaml "$PWD/stack.yaml" path --compiler-exe)
  [[ "$compiler" == /nix/store/* && $("$compiler" --numeric-version) == "$(ghc --numeric-version)" ]]
  printf "resolver: ghc-8.10.7\npackages: []\n" > stack.yaml
  if stack --stack-yaml "$PWD/stack.yaml" path --compiler-exe > stack-mismatch.log 2>&1; then
    printf "FAIL Stack accepted a mismatched compiler\n" >&2
    exit 1
  fi
  grep -Fq "8.10" stack-mismatch.log
'
pass
printf 'OUTSIDE headless coverage: GUI clipboard, macOS Keynote, Mermaid rendering and browser sandbox.\n'
