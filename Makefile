# Makefile for the dotfiles repo (Nix flake + Home Manager)
#
# The target system is detected automatically (macos / wsl / cachyos).
# Override with: make switch HOST=wsl

# --- Host detection ----------------------------------------------------------
UNAME := $(shell uname -s)
ifeq ($(UNAME),Darwin)
  HOST ?= macos
else ifneq ($(shell grep -qi microsoft /proc/version 2>/dev/null && echo wsl),)
  HOST ?= wsl
else
  HOST ?= cachyos
endif

HM := nix run '.\#home-manager' --
FLAKE := .\#$(HOST)
TEST_HOST ?= wsl
DOCKER_BUILD_ARGS ?=

.DEFAULT_GOAL := help
.PHONY: help host build switch update update-nixpkgs nvim-setup nvim-update test test-container generations gc clean

help: ## Show this help
	@echo "Host: $(HOST)  (override with HOST=cachyos|macos|wsl)"
	@echo
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk -F':.*?## ' '{printf "  %-16s %s\n", $$1, $$2}'

host: ## Show the detected host
	@echo $(HOST)

build: ## Build the configuration without activating it
	nix build --no-link ".#homeConfigurations.$(HOST).activationPackage"

switch: ## Build and activate the configuration
	$(HM) switch -b backup --flake "$(FLAKE)"

update: ## Update all flake inputs (flake.lock)
	nix flake update

update-nixpkgs: ## Update only nixpkgs (new package versions, e.g. dotnet)
	nix flake update nixpkgs

nvim-setup: ## Clone the Neovim config once, without replacing existing files
	mkdir -p "$${XDG_CONFIG_HOME:-$$HOME/.config}"
	git clone https://github.com/nruschma7/nvim-config.git "$${XDG_CONFIG_HOME:-$$HOME/.config}/nvim"

nvim-update: ## Explicitly update the Neovim config
	git -C "$${XDG_CONFIG_HOME:-$$HOME/.config}/nvim" pull --ff-only

test: ## Quickly check the currently activated modules without switching
	bash tests/check-install.sh "$(HOST)"

test-container: ## Activate and check the setup in disposable Ubuntu
	docker buildx build --platform linux/amd64 --target test --no-cache-filter test \
		--output type=cacheonly -f Dockerfile.test --build-arg HOST="$(TEST_HOST)" $(DOCKER_BUILD_ARGS) .

generations: ## List Home Manager generations
	$(HM) generations

gc: ## Delete generations older than 14 days and unused store paths
	nix-collect-garbage --delete-older-than 14d

clean: ## Remove local result links
	rm -f result result-*