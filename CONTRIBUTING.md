# Contributing

Open an issue before a large change, so the approach can be agreed first.

- Check values from the client on the server.
- Code that calls the core goes in a module that packages load, not in `fsx_lib` itself.
- New colours, positions, keys and limits go in `settings.json`, `settings.example.cfg` and [docs/configuration.md](docs/configuration.md).
- Pages show text with `textContent`, not HTML.
- No loops or timers while nothing is shown.
- Every source file starts with its SPDX license identifier.

Keep each pull request to one change. Describe what changes for the user. Contributions are accepted under the [Apache License 2.0](LICENSE).
