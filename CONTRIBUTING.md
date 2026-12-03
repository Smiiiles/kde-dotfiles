# Contributing

Thanks for wanting to help. Bug reports, ideas and pull requests are all welcome.

## Reporting a bug

Open an [issue](https://github.com/Smiiiles/kde-dotfiles/issues). Describe what you did, what you expected and what happened instead. Also say which Plasma version and distro you use, and include the output of `install.sh`. Leave out paths, IPs, keys or anything else you don't want public.

## Making a change

1. Fork the repo and branch off `main`.
2. Make your change in the existing code style. Look at the surrounding code first so it fits in.
3. Test `install.sh` on a fresh user or a VM with the same Plasma version. Check `bash -n install.sh`.
4. Open a pull request that says what changed and how you tested it.

For larger changes or new features, open an issue first, so the idea and approach can be discussed before you spend time on it.

## Review

Every pull request is reviewed before merging. Changes get extra attention when they touch:

- anything `install.sh` overwrites in your home folder
- anything run with `sudo`, like the SDDM theme
- third-party files and their licenses

If your change touches any of these, say so in the pull request and explain why it's needed.

## License

By contributing, you agree that your contributions are licensed under the GPL-2.0-or-later, the same as the rest of the project.

If you contribute code or text you didn't write, say where it's from and make sure its license allows it.
