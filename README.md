# Computer-Setup

Bootstrap a new Mac with the same dev tools used on this machine.

## Run it

This repository is private, so a fresh Mac needs GitHub access before it can clone (sign in with `gh auth login`, use a token, or [SSH keys](https://docs.github.com/en/authentication/connecting-to-github-with-ssh)). Then:

```bash
git clone git@github.com:Lumunix/Computer-Setup.git
cd Computer-Setup
./setup.sh
```

To skip Rancher Desktop (Docker):

```bash
./setup.sh --no-docker
# or: NO_DOCKER=1 ./setup.sh
```

If the repository were public, you could clone over HTTPS without authentication—for example `git clone https://github.com/Lumunix/Computer-Setup.git`. While it stays private, use `gh` or SSH as above.

The script is idempotent: re-running it skips anything already installed. It supports both Apple Silicon and Intel Macs.

## What it installs

- Xcode Command Line Tools (if missing)
- Homebrew (if missing), and `brew shellenv` in `~/.zprofile`
- From `Brewfile`: [VSCodium](https://vscodium.com/), [OpenCode](https://opencode.ai), [uv](https://docs.astral.sh/uv/), git, and [GitHub CLI](https://cli.github.com/)
- From `Brewfile.docker`: [Rancher Desktop](https://rancherdesktop.io/) (skipped with `--no-docker`)
- OpenHands CLI, via `uv tool install openhands --python 3.12 --with authlib`

After it finishes, sign in to OpenCode with `opencode auth login`, run `openhands` once to configure the LLM, and open Rancher Desktop once if it was installed.

## Add more apps

Edit `Brewfile` (or `Brewfile.docker` for Docker-related casks) and re-run `./setup.sh`.

```ruby
brew "jq"
cask "rectangle"
```

Formula and cask names are listed at [formulae.brew.sh](https://formulae.brew.sh/).