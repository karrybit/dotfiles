# dotfiles

Personal dotfiles managed with [chezmoi](https://www.chezmoi.io/).

- **chezmoi** manages configuration files (what goes in `~/.config/`, `~/.local/`, etc.)
- **Homebrew** manages applications (casks) on macOS, plus the formulae aqua
  cannot provide: aqua itself, chezmoi, libraries and Homebrew-path
  dependencies (openjdk, libpq, zsh-abbr), tools missing from or built
  from source in the aqua registry (eza on macOS, where aqua builds it with
  cargo), and gh on macOS, which the Claude desktop app runs from the home
  directory without `AQUA_GLOBAL_CONFIG`; the `work` profile also takes
  `session-manager-plugin` as a cask, since the cask pins the installer's
  sha256 while the aqua registry entry has no checksum asset
- **Profiles**: `work` and `private_minipc` are development machines.
  `private_neo` is a thin client for terminal work (shell, git/GitHub, editing,
  Codex), so it gets no language toolchains, JDK, or IDE, and its Rust
  scripts and `.config/rust` are excluded in `.chezmoiignore` so nothing
  compiles there
- **Tool sources**: profiles differ only in which tools they include; a
  given tool is installed the same way on every profile that has it, except
  chezmoi, which comes from Homebrew on macOS and apt on Linux because it is
  needed before aqua is set up. The other platform exceptions are
  eza, which aqua can only build from source on macOS, and gh, which the
  Claude desktop app on macOS cannot reach through aqua, so macOS profiles
  use Homebrew for both and Linux uses aqua. Rust-built tools aqua has no binary for
  (`dot_config/rust/package`) are installed with `cargo install`, never via
  the Brewfile
- **apt** on Linux (`private_minipc`) provides only what aqua needs to start,
  chezmoi, and the tools the aqua registry lacks (see the Linux setup below)
- **aqua** manages CLI and development tools on every profile
  (`dot_config/aquaproj-aqua/literal_<profile>/aqua.yaml`, checksum-verified;
  `literal_` keeps chezmoi from reading `private_neo` as the `private_` attribute).
  A tool missing from the standard registry goes in the profile's
  `registry.yaml` and is allowed by name in its `aqua-policy.yaml`, which
  `AQUA_POLICY_CONFIG` loads. npm's global packages stay out of the
  Brewfile (`brew bundle dump --no-npm`): `brew bundle install` runs npm
  with a PATH that lacks aqua, so aqua's npm proxy cannot start
- **npm** installs the npm-distributed CLIs on `work` (mermaid-cli, likec4,
  ccusage), the diagram zoom library `@panzoom/panzoom`, and the code
  highlighting browser build `@highlightjs/cdn-assets`, since aqua cannot
  install npm packages.
  `dot_local/share/npm-tools/package.json` pins them with exact versions and
  `package-lock.json` pins their dependencies; `chezmoi apply` runs `npm ci`
  there with aqua's node whenever the lock changes, and
  `node_modules/.bin` is on PATH. The directory's `.npmrc` sets
  `ignore-scripts`, so no dependency's install script runs. mermaid-cli
  renders with puppeteer's chrome-headless-shell, so `package.json` also
  pins `puppeteer`, and the same script installs only that browser with
  `puppeteer browsers install chrome-headless-shell`. `upup` raises each CLI to its latest version and
  puppeteer to the newest one within mermaid-cli's peer range, then commits
  the regenerated lock. Global installs (`npm install -g`) stay unused
- **uv** manages Python (`dot_config/uv/dot_python-version`) and **rustup**
  manages the Rust toolchain (not on `private_neo`), since aqua does not
  handle those runtimes

## Directory Structure

```
~/.local/share/chezmoi/       ← source (this repository)
  dot_codex/                  ← partial Codex configuration → ~/.codex/
  dot_config/                 ← configuration files → ~/.config/
  dot_local/                  ← local data/bin → ~/.local/

~/.config/                    ← live configuration files
~/.config/claude/CLAUDE.md    ← user-level agent instructions
~/.local/share/agents/docs/   ← agent source summaries and reference files
~/.local/share/agents/scripts/ ← reusable agent-operated scripts
```

`chezmoi apply` deploys source → live. The `dot_` prefix is converted to `.` (e.g. `dot_config/` → `~/.config/`).

Agent instructions and settings are managed under `dot_config/claude/`.
Skills and subagents come from the `kstack` and `karo` plugins of the
`karrybit` plugin marketplace (`karrybit/plugin-marketplace`), declared in
`dot_config/claude/settings.base.pkl`. See [AGENTS.md](AGENTS.md) for how agents interact with
this repository.

Codex's `~/.codex/config.toml` is partially managed by
`dot_codex/modify_private_config.toml`. Chezmoi enforces the public user
preferences declared there while passing machine-local state such as
`[projects]` through unchanged. Its absolute paths and values therefore never
enter this repository. The `private_` source attribute keeps the live file at
mode `0600`.

Claude Code's `~/.config/claude/.claude.json` is partially managed the same
way by `dot_config/claude/modify_private_dot_claude.json`, which declares only
the user-scope `chrome-devtools` MCP server and the workspace trust
(`hasTrustDialogAccepted`) of `$XDG_STATE_HOME/karo/agents` (`~/.local/state`
when unset), and passes the rest of that runtime state file through with `jq`.
Claude Code extends that trust to the folders below it. The server's URL guard
is described in
`dot_local/share/agents/scripts/chrome-devtools-url-guard/README.md`.

Secret environment variables live in 1Password, not in this repository.
`dot_config/zsh/zshenv.d/private_50_secrets.zsh.tmpl` reads each one with
`onepasswordRead "op://<vault>/<item>/<field>"`, so every `chezmoi apply`
asks 1Password to unlock, and the rendered
`~/.config/zsh/zshenv.d/50_secrets.zsh` holds the values in plain text at mode
`0600`. Because this repository is public, the vault and item names in each
reference are public too. The template renders nothing until the `op` CLI
(the `1password-cli` cask) is installed, and needs the 1Password app's
"Integrate with 1Password CLI" setting on.

---

## Usage

### Apply dotfiles to a new machine

#### macOS (`work`, `private_neo`)

```sh
# 1. Install Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. Install chezmoi and apply dotfiles
brew install chezmoi
chezmoi init --apply karrybit/dotfiles
```

`chezmoi init --apply` automatically, in this order:

- Clones this repository to `~/.local/share/chezmoi/`
- Prompts for machine profile: enter `work` or `private_neo`
- Runs `chezmoi apply` to deploy live files
- Executes the [run scripts](#run-scripts) (rustup and cargo packages except on `private_neo`, Claude settings, skills sync, and the Rex device policy, which asks for sudo)

aqua comes from Homebrew, so the aqua and Python `run_onchange_` scripts skip
on the first apply. Install it, then run what those scripts would have. The
second `chezmoi apply` writes the files rendered from installed casks
(terminal-browser's `setup-version`, and the 1Password secrets once the
1Password app's CLI integration is on):

```sh
# 3. Install Homebrew, aqua-managed packages, and Python
brew bundle install --file ~/.config/homebrew/Brewfile.<profile>
chezmoi apply
exec zsh -l
aqua install --all
uv python install --default --preview-features python-install-default
```

On first launch, Neovim will automatically install plugins via lazy.nvim.

#### Linux (`private_minipc`)

Ubuntu 24.04 (noble) on amd64. No Homebrew: aqua manages the CLI tools,
and apt provides what aqua needs to start, chezmoi, and what the aqua
registry lacks. The first apply installs the aqua packages
(`run_onchange_00_aqua.sh.tmpl`) and Python through the `run_onchange_`
scripts.

```sh
# 0. Install the apt packages and chezmoi, and make zsh the login shell
#    build-essential: the C linker that Rust builds and `cargo install` need
#    tree, wget, xclip (the zsh clipboard functions), unzip (Mason's archives):
#    not in the aqua registry
sudo apt update
sudo apt install -y zsh git curl build-essential tree wget xclip unzip
#    chezmoi: noble's archive has no package, so install the release's .deb
#    after checking it against the release's checksums
(cd "$(mktemp -d)" &&
  curl -sSfLO https://github.com/twpayne/chezmoi/releases/download/v2.74.2/chezmoi_2.74.2_linux_amd64.deb &&
  curl -sSfLO https://github.com/twpayne/chezmoi/releases/download/v2.74.2/chezmoi_2.74.2_checksums.txt &&
  sha256sum --ignore-missing -c chezmoi_2.74.2_checksums.txt &&
  sudo apt install -y ./chezmoi_2.74.2_linux_amd64.deb)
chsh -s "$(command -v zsh)"
```

`apt upgrade` does not update a package installed from a `.deb` file; to
update chezmoi, run its lines again with the newer version.

```sh
# 1. Bootstrap aqua v2.66.1 with aqua-installer v4.1.2, checked against the
#    checksum published in the installer's v4.1.2 release notes
curl -sSfL -O https://raw.githubusercontent.com/aquaproj/aqua-installer/v4.1.2/aqua-installer
echo "644692ba00e9bb45906aa39370fb1f2b972046ba6801b2ae348b7380c40e6a4b  aqua-installer" | sha256sum -c -
chmod +x aqua-installer
./aqua-installer -v v2.66.1
```

v2.66.1 is only the first version: `upup` runs `aqua update-aqua` on Linux
and raises aqua to the latest release. On macOS, Homebrew's upgrade raises it.

```sh
# 2. Review what the first apply would overwrite, then apply
chezmoi init karrybit/dotfiles
# When prompted, enter: private_minipc
chezmoi apply --dry-run --verbose
chezmoi apply
```

```sh
# 3. Log in with zsh and authenticate GitHub
exec zsh -l
gh auth login   # decline its Git credential setup
chezmoi apply   # now that gh is on PATH, adds gh as the GitHub credential helper
```

The Git config adds gh as the credential helper for `github.com` and
`gist.github.com` when `gh` is on PATH at apply time, so `gh auth setup-git`
is not needed; it would rewrite the helper and leave a difference that makes
`upup` stop. The helper calls the gh binary that `aqua which gh` resolves at
apply time, by absolute path, because tools such as Homebrew run Git with a
PATH that lacks aqua and its proxy. When that path changes, as with an aqua
version bump, the next `chezmoi apply` writes the new one.

On first launch, Neovim will automatically install plugins via lazy.nvim.

---

### Daily operations

```sh
chezmoi edit --apply ~/.config/zsh/.zshrc  # edit and apply
chezmoi update                              # pull and apply from another machine
```

See [docs/CHEZMOI.md](docs/CHEZMOI.md) for the full chezmoi workflow and status symbol reference.

### Sync and update

```sh
upup            # pull + apply dotfiles, update all packages, push generated commits
upup --vacuum   # the same, then run vacuum if it succeeded
vacuum          # delete tool caches and unreferenced old versions
```

When a package update fails, `upup` still runs the remaining updates, prints a
warning, and exits non-zero without pushing or running `chezmoi apply`. Commits
made by the updates that succeeded stay local until the next successful `upup`.

`brew` reads `HOMEBREW_GITHUB_API_TOKEN` from the 1Password secrets (see
above), a read-only token for `karrybit/plugin-marketplace`, the only private
repository a formula downloads from (karo-core's release asset). Until those
secrets are rendered, `brew` runs without a token and karo-core cannot be
installed or upgraded.

`vacuum` runs one `__clean_<tool>` function per tool and continues past a
failing step. It removes:

| Tool | Removed |
|------|---------|
| Homebrew (macOS) | unused dependencies, all cached downloads and old versions |
| aqua | packages unused for `AQUA_VACUUM_DAYS` days (default 60), shims and registry versions that neither the global config nor any `aqua.yaml` under the ghq root uses, the registry cache |
| Go | build, module, test, and fuzz caches, and the gopls cache |
| Cargo | `$CARGO_HOME/registry` and `$CARGO_HOME/git` |
| uv | the whole cache |
| npm | the npm cache and the node-gyp cache |

Removed caches are downloaded again on next use, so the first build after a
vacuum is slower and needs network access.

### Branch and worktree cleanup

```sh
git-vacuum             # plan only: list what would go and what is kept, and why
git-vacuum --apply     # delete the planned branches and worktrees
git-vacuum -v <repo>   # one repository, also listing protected and in-use items
```

Without arguments it covers every ghq repository and the chezmoi source.
Branches are not caches: a deleted branch cannot be downloaded again, so
`git-vacuum` is separate from `vacuum` and only plans unless given `--apply`.

A local branch goes only when its work is already on the remote:

- its tip is contained in the origin default branch, or
- a GitHub PR from it was merged and that PR's head is the local tip. A tip
  that moved after the merge is kept, since the later commits exist nowhere else.

Everything else stays and is reported: open or closed PRs, branches without a
PR, the default branch, `main`, `master`, `develop`, `trunk`, `release/*`,
`hotfix/*`, and any glob in `GIT_VACUUM_PROTECT`.

A linked worktree is removed, together with its branch, only when it is clean,
not locked, its branch qualifies as above, and its HEAD and index have not
changed for `GIT_VACUUM_MIN_AGE_HOURS` hours (default 24), so a session that
has just started keeps its checkout. `git worktree lock` keeps any worktree.
Entries whose directory is already gone are pruned. Directories under
`.claude/worktrees` that git does not track are reported and left alone.

Every deletion is appended with its SHA to
`$XDG_STATE_HOME/git-vacuum/deleted.tsv`; restore one with
`git branch <name> <sha>`.

### Datadog (`work`)

The `work` profile enables the `datadog@claude-plugins-official` Claude Code
plugin for the AP1 site and installs the Pup CLI (`DataDog/pup`) through aqua.
The plugin's MCP server is for reading Datadog; changes go through Pup. The
claude.ai Datadog connector reaches US1 only, so it does not serve AP1.

- `DD_MCP_DOMAIN=mcp.ap1.datadoghq.com` (the `env` of `settings.base.pkl`)
  points the plugin's MCP server at AP1. The plugin lets this variable override
  the domain `/ddsetup` saves, so `/ddsetup` is not needed, and a plugin update
  cannot reset the domain.
- Authenticate the MCP server once per machine: run `/mcp`, select
  `plugin:datadog:mcp`, and authenticate. Choose Read-only on the consent page.
  What the server can write is enforced on the Datadog side: the user's role
  (`mcp_write`), the organization's MCP Write Access setting, and the OAuth
  application's scopes.
- An agent or script that calls Pup passes `--read-only`, because Pup in agent
  mode auto-approves its confirmation prompts.
- `PUP_READ_ONLY=true` (`zshenv.d/20_tool_pup.zsh`) makes Pup refuse write
  commands. It guards the Pup side only and does not limit what a token can do.
- Authenticate once per machine with `pup auth login --read-only`. The consent
  page still offers Full or Limited access with Full selected, because Pup
  requests a scope the page treats as a write permission. Choosing Limited
  drops it and can break some commands, such as Database Monitoring queries.

### terminal-browser

terminal-browser (`work` profile, the Homebrew cask in `Brewfile.work`) draws
a browser in a Herdr pane. It comes from Homebrew, not aqua, because the copy
aqua unpacks fails macOS's code signature check and macOS refuses to open it.
The karo plugin's `karo-crit-open` and `karo-view-open` open it through the
`tb-view` in its `scripts/`, which names the new pane `view - <name>` when
terminal-browser is its foreground process. `karo-crit-open` reloads the tab
instead when one already
shows the review's `http://localhost:<port>`, and otherwise points a tab
showing a crit review at the new URL when crit no longer answers on that tab's
port, so a review reopened on a new port keeps its tab and each running review
keeps its own;
closing the pane ends its browser, and the daemon exits 15 seconds after the
last one. Chezmoi keeps three of its files:

| File | Content |
|------|---------|
| `~/.config/terminal-browser/settings.json` | Update checks and usage and crash telemetry off, and `render.presenter` `full`: v0.19.0's differential drawing leaves stale cells in a Herdr pane after scrolling and selecting. Written only when missing (`create_`), so `terminal-browser config set` changes stay |
| `~/.local/state/terminal-browser/skills-choice` | `no`: no agent skill links |
| `~/.local/state/terminal-browser/setup-version` | `<version> <install root>`, rendered from the installed cask's folder under `/opt/homebrew/Caskroom/terminal-browser/`, and not written until the cask is installed. While it matches the running install, terminal-browser skips its first-run setup, which links agent skills and edits editor settings |

The version is raised by `brew upgrade` in `upup`, like every cask;
`terminal-browser upgrade` only prints that command for a Homebrew install.
`upup` runs `chezmoi apply` after the upgrade, which rewrites `setup-version`
for the new version. After a `brew upgrade` outside `upup`, run `chezmoi apply`
before opening a terminal-browser pane; a pane opened in between runs the
first-run setup once.

terminal-browser names its state, data, cache, and profile folders
`terminal-browser-<hash>` after a hash of the install root with the Caskroom
version removed, so the folders stay across versions. A folder made by another
install root is left over: `cat ~/.local/share/terminal-browser-*/install`
prints each folder's root, and for a root other than the cask's, close every
terminal-browser pane and remove `~/.local/share/terminal-browser-<hash>`,
`~/.local/state/terminal-browser-<hash>`, `~/.cache/terminal-browser-<hash>`,
and `~/Library/Application Support/terminal-browser-<hash>`.

`brew uninstall --zap --cask terminal-browser` also removes the agent skill
links and the `~/.local/share`, `~/.cache`, and `~/.local/state` folders,
including the two chezmoi-kept files above, which the next `chezmoi apply`
writes again. It leaves `~/.config/terminal-browser` and
`~/Library/Application Support/terminal-browser-<hash>`.

### run scripts

These run automatically during `chezmoi apply`: `run_onchange_` scripts when
their tracked content changes, `run_` scripts on every apply.

| Script | Trigger | Action |
|--------|---------|--------|
| `run_onchange_00_aqua.sh.tmpl` | The profile's `aquaproj-aqua/<profile>/` changed | `aqua install` for the profile's global config |
| `run_onchange_00_rustup.sh` | First apply | Install rustup into `$CARGO_HOME` and set the stable toolchain as default (its default profile includes clippy and rustfmt), and add the `llvm-tools-preview` component that cargo-llvm-cov needs |
| `run_onchange_02_cargo_packages.sh.tmpl` | `rust/package` changed | `cargo install` for packages not managed elsewhere |
| `run_onchange_03_claude_settings.sh.tmpl` | macOS only: Claude settings pkl files changed | Regenerate `~/.config/claude/settings.json` |
| `run_onchange_04_prune-skills.sh.tmpl` | Skills directly under `dot_config/claude/skills/` changed | Remove skills deployed directly under `~/.config/claude/skills/` whose source entry is gone (chezmoi leaves such targets in place) |
| `run_onchange_07_uv_python.sh.tmpl` | `uv/.python-version` changed | `uv python install` for the pinned version, linking `python`/`python3` |
| `run_09_rex-device-policy.sh.tmpl` | Every apply, on profiles whose Brewfile has `cask "rex-app"` | Write Rex's device policy, which turns off Tailscale, pairing, and TCP and anonymous listeners, to `/Library/Application Support/rex/device-policy.jsonc` as root:wheel 0644. It asks for sudo only when the file's content, owner, or mode differs |

---

## Reference

- [docs/CHEZMOI.md](docs/CHEZMOI.md) — chezmoi 操作、status シンボル
- [docs/HERDR.md](docs/HERDR.md) — herdr キーバインド一覧、agent state、Claude Code 連携
- [docs/TMUX.md](docs/TMUX.md) — tmux キーバインド一覧（herdr 移行期間中の参照用）
- [docs/WRITING.md](docs/WRITING.md) — 文書作成の Skill 運用（場面ごとの Skill の使い分けと動作確認）
