# Computer-Setup

One bash script plus two [Homebrew Bundle](https://github.com/Homebrew/homebrew-bundle) files to set up a **new or freshly reset Mac** with a small, opinionated dev stack: Xcode Command Line Tools, Homebrew, common CLI tools, a code editor, optional local Docker, and the OpenHands CLI.

You do not need to know the author or trust this repo blindly—treat it like any bootstrap you run on your machine: skim [`setup.sh`](setup.sh), fork and edit the Brewfiles if you want different packages, then run it.

## Who this is for

- **macOS users** (Apple Silicon or Intel) who want a repeatable first-hour setup.
- **Anyone** comfortable running a shell script that installs software via Apple’s CLT installer, Homebrew, and `uv`.
- **Not** a fit if you need a minimal/corporate-locked machine profile, Linux, or Windows—the script is macOS-only and installs GUI apps via Homebrew casks.

## Requirements

| Requirement | Why |
|-------------|-----|
| **macOS** | The script uses `xcode-select`, Homebrew paths, and `open -a` for apps. |
| **Apple Silicon or Intel** | Homebrew and package paths differ by architecture; the script detects both. |
| **Administrator account** | Installing [Xcode Command Line Tools](https://developer.apple.com/xcode/resources/) and [Homebrew](https://brew.sh/) may prompt for your password or require GUI approval. |
| **Network access** | Downloads CLT (if needed), Homebrew’s install script, brew packages, and the OpenHands Python tool. |
| **Time and attention** | The CLT installer shows a **system dialog** you must confirm; first launch of some apps may trigger **Gatekeeper** prompts. |

## Quick start

### Clone and run (recommended)

Uses `git` from this repo (after CLT). On a **brand-new Mac**, the first `git` use often triggers the **Xcode Command Line Tools** dialog—the script will also install CLT if they are still missing, so expect one GUI step early on.

```bash
git clone https://github.com/Lumunix/Computer-Setup.git
cd Computer-Setup
./setup.sh
```

If `./setup.sh` is “permission denied” (unusual with `git clone`, common with a tarball—see below), run:

```bash
bash setup.sh
```

### One-liner without `git` (tarball)

`curl` is built into macOS, so you can download the repository without cloning. GitHub’s tarball does **not** always preserve the executable bit on `setup.sh`, so this one-liner runs it with `bash`:

```bash
tmpdir=$(mktemp -d) && curl -fsSL https://github.com/Lumunix/Computer-Setup/archive/refs/heads/main.tar.gz | tar xz -C "$tmpdir" && bash "$tmpdir/Computer-Setup-main/setup.sh"
```

The script resolves `Brewfile` and `Brewfile.docker` from its own directory, so it does not matter where the temp folder lives.

### Skip Docker (Rancher Desktop)

```bash
./setup.sh --no-docker
# equivalent:
NO_DOCKER=1 ./setup.sh
```

See [`setup.sh --help`](setup.sh) for options.

## What gets installed

The script runs in order: **Xcode CLT** → **Homebrew** → **`brew bundle`** from [`Brewfile`](Brewfile) → optional [`Brewfile.docker`](Brewfile.docker) → **OpenHands** via `uv`.

| Item | Source | Notes |
|------|--------|--------|
| [Xcode Command Line Tools](https://developer.apple.com/xcode/resources/) | `xcode-select --install` | Skipped if already present. |
| [Homebrew](https://brew.sh/) | Official install script (via `curl`) | Skipped if `brew` is already on disk. |
| [git](https://git-scm.com/) | `Brewfile` | Also satisfies tooling after CLT. |
| [GitHub CLI (`gh`)](https://cli.github.com/) | `Brewfile` | |
| [uv](https://docs.astral.sh/uv/) | `Brewfile` | Used to install OpenHands and manage Python tool envs. |
| [OpenCode](https://opencode.ai) | `Brewfile` | CLI; run `opencode auth login` after setup. |
| [VSCodium](https://vscodium.com/) | `Brewfile` (cask) | GUI editor. |
| [Rancher Desktop](https://rancherdesktop.io/) | `Brewfile.docker` (cask) | Local Docker/Kubernetes; **omitted** with `--no-docker`. |
| [OpenHands CLI](https://github.com/All-Hands-AI/OpenHands) | `uv tool install openhands --python 3.12 --with authlib` | Separate from the Brewfile; includes **authlib** for auth-related features. |

Package names and versions follow Homebrew and PyPI at install time. Look up formulae and casks on [formulae.brew.sh](https://formulae.brew.sh/).

## What the script changes on your system

- **Installs system/developer tooling** via Apple’s CLT installer and Homebrew (under `/opt/homebrew` or `/usr/local`, depending on CPU).
- **Appends to `~/.zprofile`** (if needed) a single line: `eval "$(…/brew shellenv)"`, so new login shells see Homebrew. Existing `brew shellenv` lines are left unchanged.
- **Runs `uv tool update-shell`**, which adjusts your shell startup file(s) so tools installed by `uv` (including OpenHands) are on `PATH`—typically under `~/.local/bin`.
- **During the run**, prepends `~/.local/bin` to `PATH` in the current session so the OpenHands install step can succeed.
- **Does not** delete files, change macOS security settings, or modify the script’s source tree—only installs software and updates shell config as above.

## Idempotency

Safe to re-run. The script checks for existing CLT, Homebrew, the `brew shellenv` snippet, and an existing OpenHands `uv` tool before redoing those steps. `brew bundle` generally skips formulae and casks that are already satisfied. Re-running after you edit a Brewfile will install any newly listed packages.

## After setup

1. **OpenCode** — sign in to your AI provider:  
   `opencode auth login`
2. **OpenHands** — run once and follow the prompts for provider, model, and API key:  
   `openhands`
3. **Rancher Desktop** (if installed) — open the app once so the Docker engine is ready for `openhands serve`:  
   `open -a "Rancher Desktop"`
4. **Shell** — open a **new terminal window** or run `source ~/.zprofile` so `brew` and `uv` tools are on your `PATH` in every session.

## Customize (fork and edit)

1. [Fork](https://github.com/Lumunix/Computer-Setup/fork) this repository (or maintain your own copy).
2. Edit [`Brewfile`](Brewfile) for CLI tools and apps, and [`Brewfile.docker`](Brewfile.docker) for Docker-related casks.
3. Run `./setup.sh` again from your clone.

Example Brewfile entries:

```ruby
brew "jq"
cask "rectangle"
```

## Troubleshooting

| Symptom | What to try |
|---------|----------------|
| **Stuck on “Waiting for Command Line Tools…”** | Complete the macOS CLT dialog (Software Update). If an install is already in progress, wait for it to finish. |
| **`brew: command not found`** in a new tab | Run `source ~/.zprofile` or open a new terminal; confirm `brew shellenv` appears in `~/.zprofile`. |
| **`openhands: command not found`** | Ensure `~/.local/bin` is on `PATH` (re-run setup or `uv tool update-shell`), then open a new shell. |
| **Gatekeeper / “app can’t be opened”** for VSCodium or Rancher Desktop | Open **System Settings → Privacy & Security** and allow the app, or right‑click the app → **Open** once. |
| **OpenHands auth / OAuth errors** | This repo installs OpenHands with `--with authlib`. If you installed OpenHands elsewhere without authlib, align with: `uv tool install openhands --python 3.12 --with authlib`. |
| **Tarball one-liner: permission denied on `./setup.sh`** | Use `bash …/setup.sh` as in the one-liner above. |
| **Homebrew install fails** | Check network, disk space, and admin rights; see [Homebrew’s documentation](https://docs.brew.sh/Installation). |

## Uninstalling

There is no uninstall script. Remove pieces you do not want manually:

```bash
# Homebrew packages from this repo’s Brewfiles (adjust if you added more)
brew uninstall git gh uv opencode
brew uninstall --cask vscodium
brew uninstall --cask rancher   # if you installed Docker

# OpenHands CLI
uv tool uninstall openhands
```

Remove the `brew shellenv` line from `~/.zprofile` if you no longer use Homebrew. Undo `uv`-related PATH lines in the file(s) that `uv tool update-shell` modified (often `~/.zshrc` or similar—check the comment `uv` adds). Uninstalling Homebrew itself is described in the [Homebrew FAQ](https://docs.brew.sh/FAQ#how-do-i-uninstall-homebrew).

Xcode Command Line Tools are optional to remove and are shared by many developers; Apple documents removal separately if you need it.

## Security

**Read [`setup.sh`](setup.sh) before you run it.** It is short, linear bash with no obfuscation. In summary it:

- Invokes Apple’s `xcode-select --install` and waits for CLT.
- Downloads and runs Homebrew’s **official** install script from `raw.githubusercontent.com/Homebrew/install`.
- Runs `brew bundle` against the Brewfiles in this repository.
- Runs `uv tool install` for OpenHands from PyPI with Python 3.12 and the `authlib` extra.

Only run it if you are comfortable with those behaviors and with the packages listed in [`Brewfile`](Brewfile) and [`Brewfile.docker`](Brewfile.docker). Pin or fork the repo if you need a fixed revision instead of tracking `main`.

## Repository layout

| File | Role |
|------|------|
| [`setup.sh`](setup.sh) | Main bootstrap script |
| [`Brewfile`](Brewfile) | Core CLI tools and VSCodium |
| [`Brewfile.docker`](Brewfile.docker) | Rancher Desktop (optional) |

Questions or improvements: [open an issue](https://github.com/Lumunix/Computer-Setup/issues) or send a pull request.

## License

Released under the [MIT License](LICENSE).