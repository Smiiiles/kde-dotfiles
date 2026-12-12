# Security policy

## Supported versions

Only the latest release gets fixes.

## Scope

This covers the installer, scripts, configs and custom QML widgets in this repository, especially anything running with `sudo` or overwriting files in `$HOME`.

Report vulnerabilities in KDE Plasma, Nobara, Fedora, SDDM or upstream themes and packages installed by the script to those projects instead, unless the issue comes from how this repository configures or installs them.

## Verifying releases

No compiled binaries are shipped. Release assets include GitHub build provenance attestations and a `SHA256SUMS` file.

- **Attestation:** `gh attestation verify <file> -R Smiiiles/kde-dotfiles`
- **Checksum:** compare the file's SHA-256 hash against `SHA256SUMS` on the release page

## Reporting a vulnerability

Please don't open a public issue. Use one of these instead:

- **GitHub:** open the Security tab and click Report a vulnerability. This creates a private advisory that only you and I can see.
- **Email:** smiles.foil072@passinbox.com

Include what's affected, how to reproduce it and what an attacker could do with it. Confirmed issues get fixed in a new release, and you get credited in the advisory unless you'd rather stay anonymous.
