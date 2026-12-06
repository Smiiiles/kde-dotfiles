# Contributing

Thanks for wanting to help. Bug reports, ideas and pull requests are all welcome.

## Reporting a bug

Open an [issue](https://github.com/Smiiiles/kde-dotfiles/issues). Describe what you did, what you expected and what happened instead. Also say which Plasma version and distro you use, and include the output of `install.sh`. Leave out paths, IPs, keys or anything else you don't want public.

## Making a change

1. Fork the repo and branch off `main`.
2. Test `install.sh` on a new user account or a VM with the same Plasma version, never on your own desktop. A test user:

   ~~~
   sudo useradd -m dotfiles-test && sudo passwd dotfiles-test
   ~~~

3. Run the same check as CI:

   ~~~
   shellcheck -S error -e SC2148 install.sh
   ~~~

4. If users will notice the change, add a line under `[Unreleased]` in [CHANGELOG.md](CHANGELOG.md).
5. Open a pull request that says what changed and how you tested it.

Open an issue first for bigger changes or new features, so we can agree on the approach before you spend time on it.

## Be careful with

- anything that overwrites files in the home folder. People run this on their own setup, and an overwritten config is gone
- anything run with `sudo`. It changes system files, like the SDDM theme, not just your own config

Say in the pull request if your change touches any of these, and why.

## License

By contributing, you agree that your contributions are licensed under the GPL-2.0-or-later, the same as the rest of the project.

If you contribute code or text you didn't write, say where it's from and make sure its license allows it.
