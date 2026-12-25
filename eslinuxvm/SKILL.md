---
name: eslinuxvm
description: >-
  Managing headless ES Linux VMs (for example neerajsi_lx1) reached over SSH
  or VS Code Remote SSH: which sign-in feeds which tool (az, AzureAuth,
  Cargo/msrustup, Git Credential Manager, gh), browser versus device-code
  login, and where credentials are stored.
  WHEN the user says - eslinuxvm, lx1, vm auth, git credential manager, gcm
  browser login, cargo 401, msrustup auth, azureauth, gpg credential store,
  cannot persist token cache.
---

# Managing ES Linux VMs

These VMs are headless: SSH logins have no usable desktop, so interactive
sign-in goes through device code or VS Code's `$BROWSER` forwarding. Never copy
credentials onto them by hand.

## Which sign-in feeds which tool

Each tool keeps its own token cache. Signing in to one does not sign in to the
others.

| Tool | Token cache | Sign in |
|---|---|---|
| `az` CLI, `az artifacts` | Azure CLI (`~/.azure`) | `az login` |
| Cargo registries (msrustup credential provider) | AzureAuth | `azureauth ado token --mode devicecode > /dev/null` |
| Git to Azure DevOps / GitHub Enterprise | Git Credential Manager (GCM) | `git fetch`; see below |
| `gh` | per-host `gh` token | `gh auth login -h msft.ghe.com` |

### Cargo and msrustup

- `~/.cargo/config.toml` lists
  `global-credential-providers = ["msrustup", "cargo:token"]`. msrustup calls
  AzureAuth, which opens a browser unless AzureAuth's own cache is signed in,
  so `az login` alone still fails with a browser timeout or 401.
- `MSRUSTUP_ACCESS_TOKEN` and `MSRUSTUP_PAT` only affect `msrustup` toolchain
  downloads, not the Cargo credential provider.
- One-off fallback without writing credentials to disk: for that command only,
  set `CARGO_REGISTRY_GLOBAL_CREDENTIAL_PROVIDERS=cargo:token` and
  `CARGO_REGISTRIES_<NAME>_TOKEN="Bearer $(az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 --query accessToken -o tsv)"`
  for each registry in `.cargo/config.toml`.

### Git without GCM

For one noninteractive Azure DevOps fetch using AzureAuth's cache:
`git -c "http.extraHeader=Authorization: $(azureauth ado token --output headervalue)" fetch`.

## Git Credential Manager

- **Version matters.** GCM 2.7.2 and later detect VS Code Remote SSH
  (`VSCODE_IPC_HOOK_CLI` and `BROWSER` set, `SSH_CONNECTION` set, `SSH_TTY`
  unset) and sign in through the client's browser. Older versions require a
  `DISPLAY` and fall back to device code. Check
  `git-credential-manager --version`. Upgrade with the official `.deb`
  (`gcm-linux-x64-<ver>.deb` from git-ecosystem/git-credential-manager
  releases) and `sudo dpkg -i`; Git config and stored credentials are kept.
- **Browser sign-in on older GCM**, from a VS Code terminal:

  ```bash
  mkdir -p /tmp/gcm-shim && ln -sf "$BROWSER" /tmp/gcm-shim/xdg-open
  PATH=/tmp/gcm-shim:$PATH DISPLAY=:99 GCM_MSAUTH_FLOW=system git fetch        # Azure DevOps
  PATH=/tmp/gcm-shim:$PATH DISPLAY=:99 GCM_GITHUB_AUTHMODES=browser git fetch  # GitHub Enterprise
  rm -rf /tmp/gcm-shim
  ```

  Never use `DISPLAY=:0`: `xdg-open` then opens the browser on the VM's own
  desktop session. `DISPLAY=:99` only satisfies GCM's check; the shim sends the
  URL to VS Code, which forwards GCM's `localhost` redirect port.
- **Plain SSH terminals:** use device code (`GCM_MSAUTH_FLOW=devicecode`,
  `GCM_GITHUB_AUTHMODES=device`).

### Credential store

Use the GPG store. The `cache` store is memory-only (12 hours with
`--timeout 43200`). The Secret Service store needs an unlocked keyring, which
SSH key logins never unlock, and GCM can delete a stored credential when the
keyring is locked (GCM issue #694).

```bash
git config --global credential.credentialStore gpg
gpg --quick-gen-key "Name <alias@microsoft.com>" ed25519 sign,cert 3y   # if no key yet
gpg --list-secret-keys --keyid-format long                              # note the key ID
mkdir -m 700 -p ~/.password-store
echo <KEYID> > ~/.password-store/.gpg-id && chmod 600 ~/.password-store/.gpg-id
grep -q GPG_TTY ~/.bashrc || echo 'export GPG_TTY=$(tty)' >> ~/.bashrc
```

`pass init <KEYID>` is equivalent to the `.gpg-id` step; GCM only needs the
file. `GPG_TTY` lets `gpg-agent` prompt in an SSH terminal. Raise
`default-cache-ttl` and `max-cache-ttl` in `~/.gnupg/gpg-agent.conf` to be
prompted less often.

### "cannot persist Microsoft authentication token cache securely"

GCM's separate Microsoft (MSAL) token cache only supports the keyring, so it
falls back to `~/.local/.IdentityService/msal.cache`. The warning is harmless;
keep that directory `700` and the file `600`. To avoid the plain-text fallback,
unlock the keyring for all of the user's sessions with
`gnome-keyring-daemon --replace --unlock` (enter the password, then Ctrl-D).
