# Development dotfiles

Run `./install.sh` from a checkout you plan to keep. It symlinks the shared
dotfiles, scripts, and Copilot skills into your home directory. It leaves
existing files and unrelated links alone; back up and move them aside before
rerunning the installer if you want to adopt the shared settings.

- **Bash:** If your `~/.bashrc` does not already load `~/.bash_aliases`, add
  `[[ -r "$HOME/.bash_aliases" ]] && . "$HOME/.bash_aliases"` to its interactive
  section. The shared aliases add `~/bin` to `PATH` and use `${FUN_ROOT:-$HOME/fun}`
  as the parent directory for the `FunOS` and `StorageClient` checkouts. Set
  `FUN_ROOT` in your local startup file if those checkouts live elsewhere.
- **Completion:** The installer links a jj completion into bash-completion's
  per-user directory, where it loads on first use. This requires the
  `bash-completion` package to be sourced from `~/.bashrc` (the Debian/Ubuntu
  default).
- **Readline:** `~/.inputrc` enables case-insensitive completion and Tab cycling.
- **Git:** Add this at the top of your local `~/.gitconfig` once:

  ```gitconfig
  [include]
      path = ~/.gitconfig.shared
  ```

  This selects Vim and tells Git to ignore `settings.json` globally (already
  tracked files are unaffected). Later entries in `~/.gitconfig` can override
  these settings. Keep Git identity and credential helpers local.
- **jj:** The shared `~/.jjconfig.toml` sets Vim and defines aliases but leaves
  diff and merge tool selection at jj's defaults. Keep identity and overrides
  in `${XDG_CONFIG_HOME:-$HOME/.config}/jj/config.toml`. On WSL with Beyond
  Compare 5 at its default Windows installation path, run
  `./install.sh --with-wsl` to link the Beyond Compare settings into jj's
  `conf.d` directory. Launch jj with `~/bin` on `PATH` so it can find the wrappers.
- **Agency:** The installer links `agency/agency.toml` into `~/.local/agency`
  (or the absolute directory set in `AGENCY_GLOBAL_CONFIG_PATH`) if no global
  config exists. From an Azure DevOps checkout, run `agency copilot --profile devops`
  to enable the Azure DevOps and Bluebird MCPs using the checkout's Git remote.
  Keep credentials and any fixed organization, project, repository, or branch
  settings local. To customize the profile without changing the shared file,
  add overrides under `profiles.devops.mcps.builtins` in a local workspace config.

`./install.sh --remove` removes only links to this checkout. Remove the
`~/.gitconfig.shared` include from your local `~/.gitconfig` if you no longer
intend to use it.
