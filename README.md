<p align="center"><img src="docs/screenshots/icon.png" width="128" alt="Space Recorder icon"></p>

# Space Recorder

A small macOS menu bar voice recorder. Click the icon and press Space to record. Do the same to stop.

<img src="docs/screenshots/menu.png" width="340" alt="Menu with Start Recording and recent recordings"> <img src="docs/screenshots/menu-dark.png" width="340" alt="The same menu in dark mode">

Recordings are `.m4a` files, saved in `~/Music/SpaceRecorder` unless you choose another folder.

## Install

1. Download `SpaceRecorder.zip` from the [latest release](https://github.com/nduongg04/space-recorder/releases/latest) and unzip it.
2. Move `Space Recorder.app` to Applications and open it. macOS blocks it, because the app is not notarized by Apple.
3. Go to System Settings › Privacy & Security, scroll down, and click **Open Anyway**.

You only do this once per download. Or build it yourself, which avoids the warning.

## Build

Needs macOS 13 or later and Xcode or its Command Line Tools.

```sh
./build.sh           # builds "Space Recorder.app" here
./build.sh install   # also copies it to /Applications
```

The build uses your Apple Development certificate if you have one, and ad-hoc signing if not. With ad-hoc signing, macOS may ask for microphone access again after each build.

## Screens

| Setup | Setup, dark |
|---|---|
| <img src="docs/screenshots/setup.png" width="380" alt="Setup window asking for microphone access"> | <img src="docs/screenshots/setup-dark.png" width="380" alt="Setup window in dark mode"> |

| Microphone access off | No microphone |
|---|---|
| <img src="docs/screenshots/setup-denied.png" width="380" alt="Setup window linking to System Settings"> | <img src="docs/screenshots/setup-no-microphone.png" width="380" alt="Setup window with no microphone found"> |

| Setup done | Settings |
|---|---|
| <img src="docs/screenshots/setup-ready.png" width="380" alt="Setup window with microphone allowed"> | <img src="docs/screenshots/settings.png" width="380" alt="Settings window"> |

| Menu while recording | No recordings yet |
|---|---|
| <img src="docs/screenshots/menu-while-recording.png" width="340" alt="Menu with Stop Recording"> | <img src="docs/screenshots/menu-empty.png" width="302" alt="Menu with no recordings"> |

| Recording actions | Error |
|---|---|
| <img src="docs/screenshots/menu-recording-actions.png" width="182" alt="Play, Show in Finder and Move to Trash"> | <img src="docs/screenshots/error.png" width="260" alt="Error alert"> |

| Menu bar, idle | Menu bar, recording |
|---|---|
| <img src="docs/screenshots/menubar-idle.png" height="29" alt="Waveform icon"> | <img src="docs/screenshots/menubar-recording.png" height="29" alt="Red dot and timer"> |

## License

[MIT](LICENSE)
