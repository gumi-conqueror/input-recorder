# input-recorder

A small Windows utility for recording input from unfamiliar devices and exporting data for analysis on another computer.

## What works

- Enumerate Raw Input keyboards, mice, and generic HID collections, including vendor-defined usages.
- Capture background input; each event records its source interface and connection generation.
- Keep every report in a HID batch, including reports the application cannot interpret.
- Save device paths, available VID/PID and serial information, container IDs, and HID capability snapshots.
- Record to SQLite, add action markers, and export only the selected devices to a ZIP analysis bundle.
- Reopen a saved SQLite recording and export a different device selection.
- Restart with administrator permissions when requested, preserving the data directory and selected interfaces.

## Run

Download the Windows x64 artifact from [a successful build](https://github.com/gumi-conqueror/input-recorder/actions/workflows/build.yml), unpack the ZIP, and run `input-recorder.exe`. A working Direct3D 12 adapter and driver are required; there is no OpenGL or Vulkan fallback. The package includes dependency notices; no installer is needed.

Build on Windows x64 with the MSVC C++ build tools installed:

```powershell
cargo run --locked
cargo build --release --locked
./scripts/package.ps1
```

Recordings go to `data\recordings` beside `input-recorder.exe`. The UI shows the data folder; use **Change folder** or `--data-dir PATH` to choose another location. Opening the application writes nothing, and it never falls back to AppData or a temporary directory when a location is unwritable. Export working files stay beside the chosen ZIP until the export ends.

The application starts with standard permissions. Use **Restart as administrator**, or launch with `--elevate`, if you want to retry restricted device access. Declining UAC keeps standard mode available. Administrator privileges do not provide UI Access or bypass every driver restriction.

```powershell
# Enumerate device metadata without opening the GUI.
cargo run --locked -- --list-devices --data-dir target/diagnostics

# Explicitly record all discovered interfaces for a bounded interval and export them.
cargo run --locked -- --record-seconds 5 --data-dir target/diagnostics

# Check DX12 initialization and close automatically without recording input.
cargo run --locked -- --smoke-test --data-dir target/smoke
```

CLI diagnostics write their results under the chosen data directory. The release executable uses the Windows GUI subsystem, so command-line status text may not appear in an interactive terminal.

## Capture workflow

1. Connect the target device and click **Refresh devices**.
2. Select its interfaces. Use **Details** to distinguish similar names or composite-device collections.
3. Click **Start recording**. Record a short idle interval, then perform one action at a time.
4. Add markers such as `Press button A`, `Move stick left`, or `Release pedal`.
5. Click **Stop** and wait for the saved-recording message.
6. Select the interfaces to share and click **Export selected**.

New interfaces are discovered during recording, but the recording selection is fixed. Refresh and start another recording to include new devices. **Unattributed input** is a separate selectable group; these events are not assigned to a guessed physical device. Preview updates may be skipped independently of recording. Known capture loss is counted and included in the bundle.

## Export

The ZIP analysis bundle can be inspected without the target device or its driver. See [the bundle format](docs/bundle-format.md) for its files, timing, raw formats and completeness status.

## Current limits

This first implementation uses Windows Raw Input. Devices absent from that API, direct shared HID reads, GameInput/XInput-only controllers, MIDI, Pointer-based touch/pen capture, and proprietary serial/BLE protocols need additional backends. RDP and some precision-touchpad input cannot be attributed reliably. Device enumeration and capability reads can succeed even when input reports are unavailable.

Only the current interactive Windows session is targeted. IME text reconstruction, other user sessions, audio/video recording, and the secure desktop are outside the current scope. Device macros and virtual devices cannot always be distinguished from manual input.

Not yet validated on hardware: a real UAC prompt, restricted device access after elevation, rapid reconnects, input-rate saturation, other GPUs, and a clean Windows installation.

Real recordings may contain key activity and device serial numbers. They remain local until you export and share them.

## License

GNU General Public License v3.0 only (`GPL-3.0-only`). See [LICENSE](LICENSE).
