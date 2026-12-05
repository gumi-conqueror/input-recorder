# Project rules

- Scope is input capture, device identification and export, with a plain UI and no themes.
- Mark a device family or backend as working in the README only after a real-hardware test.
- Opening the app writes nothing; data goes only beside the executable or into a folder the user chose.
- Capture never depends on UI rendering. Keep every report, even unparseable ones, and count all known loss.
- Never commit real recordings, exported bundles or device serial numbers; tests use synthetic data.
- Code, UI text and commit messages are in English. Run the fmt, Clippy and test steps of `.github/workflows/build.yml`, then commit and push each completed major logic change with a short single-line message.
