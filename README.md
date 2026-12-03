# Ultharness Homebrew tap

Install Ultharness 0.15.0 by compiling its native Mac app locally. This source formula is free to install and pins a reviewed public source commit with a verified SHA-256 checksum.

## Requirements and installation

Requires macOS 14 or later, [Homebrew](https://brew.sh), and Apple Command Line Tools. Install the free Apple tools if needed:

```sh
xcode-select --install
```

Then run:

```sh
brew install atulvjd/ultharness/ultharness
ultharness
```

If Homebrew asks you to trust the formula, review [Formula/ultharness.rb](Formula/ultharness.rb), run `brew trust --formula atulvjd/ultharness/ultharness`, then retry. The initial build takes a few minutes. Quit any other Ultharness copy before launching the Homebrew version.

Homebrew installs Node.js as a dependency. The app uses small executable wrappers pointing to Homebrew's stable Node, npm and npx paths so Homebrew can update the runtime and its libraries. Keep Node installed while using Ultharness. No developer workspace, `.env` file, credentials or local database is packaged.

## macOS security and permissions

Local compilation normally avoids the Gatekeeper approval associated with downloading an unsigned prebuilt app. This formula does not notarize the app, disable Gatekeeper, remove quarantine attributes, or grant privacy permissions. Managed Macs and additional security policies can behave differently.

macOS may ask for access to Documents, projects or other protected folders. Approve only the access you want to use. Provider accounts, API keys and optional agent CLIs are configured separately; Homebrew does not supply them.

Launch from the command above, or reveal the exact Homebrew-managed app in Finder:

```sh
open -R "$(brew --prefix ultharness)/Ultharness.app"
```

Use that app when granting privacy permissions. Keep it in Homebrew rather than copying it into Applications; a copied app is a separate installation and will not receive Homebrew updates. It is not a portable bundle for copying to another Mac.

## Upgrade and uninstall

```sh
brew update
brew upgrade atulvjd/ultharness/ultharness
```

An upgrade becomes available when the maintainer updates the pinned source version. Quit the app before upgrading. To remove it:

```sh
brew uninstall ultharness
brew untap atulvjd/ultharness
```

Personal settings, workspaces, credentials and macOS permissions remain in place. Uninstalling does not delete personal data.

## Maintaining the formula

Update the immutable source commit, version and archive checksum together, then test a source installation and `brew test atulvjd/ultharness/ultharness`. Increment `revision` for packaging-only changes. Keep this as a source formula without binary bottles to preserve local compilation.

The upstream repository currently has no license file; this tap does not assign a license to upstream source. GitHub Actions tests installation and the installed bundle on a hosted Mac for each push. See [test results](https://github.com/atulvjd/homebrew-ultharness/actions).
