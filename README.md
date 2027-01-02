# nix

Nix flake for [playbook](https://github.com/amplifiedengineer/playbook) and [AE Agent Budget Dashboard](https://github.com/amplifiedengineer/aetop) (`aetop`).

| Output | Run | What it is |
|---|---|---|
| `playbook` | `nix run github:amplifiedengineer/nix#playbook` | The Claude Code plugin toolkit and its binary. |
| `aetop` | `nix run github:amplifiedengineer/nix#aetop` | AE Agent Budget Dashboard: the terminal dashboard of Claude Code and Codex usage. |

## Install

```bash
nix profile install github:amplifiedengineer/nix#playbook
nix profile install github:amplifiedengineer/nix#aetop
```

Upgrade with `nix profile upgrade playbook` or `nix profile upgrade aetop`. playbook 0.46.0 removed `pbtop`. The flake has no `pbtop` output.

Install aetop before you run `aetop setup`. Setup writes the path of `aetop` into the background service and the hooks need `aetop` on PATH. `nix run` alone does not put it there.

## What the flake does

The flake fetches the prebuilt release binary for `x86_64-linux`, `aarch64-linux`, `aarch64-darwin` or `x86_64-darwin` and checks it against a fixed hash. It does not build from source.

The `pbdoc` document converter is not part of the flake. Use Homebrew or `install.sh` if you need `playbook doc`.

A Nix install is read-only. The automatic update of playbook shows a notice that the install directory is not writable, and `playbook update` stops with "cannot write to" the store path. Update with `nix profile upgrade playbook` instead. Your config is not touched.

## Versions

Do not edit the versions or hashes by hand.

- playbook: a playbook release opens a pull request here that changes the `releases` block of `flake.nix`.
- aetop: the `release` workflow of this repository opens a pull request that changes `aetop.json`. An aetop release starts it, and it also runs every six hours.

`main` is one release behind for a short while after each release. To pin a version, use the merge commit of its pull request, `chore(release): nix flake X.Y.Z` for playbook or `chore(release): aetop X.Y.Z` for aetop. For example `github:amplifiedengineer/nix/<commit>#aetop`. To roll back, pin the commit of the earlier pull request. The older hashes stay valid because release assets do not change.

## Security

See [SECURITY.md](SECURITY.md).
