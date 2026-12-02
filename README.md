## MenuClock

### Overview

A simple menubar world clock for Apple macOS, with a countdown timer and a stopwatch. Powered by Swift and Cocoa(AppKit).

### Features

- **World clock**: shows the time in any time zone, picked from the
  Time Zones menu. Defaults to UTC.
- **Timer** (⌘T): set hours, minutes and seconds in the Timer Settings
  window. While it runs, the menu bar shows the remaining time instead
  of the clock. When it reaches 00:00:00 it can:
  - blink in the menu bar
  - play the system alert sound, once or repeating
  - show an alert window, with an option to restart the timer
- **Stopwatch** (⌘S): counts up from 00:00:00 in the menu bar.
- **Pause / Resume** (⌘P) and **Stop** for both. Only one timer or
  stopwatch runs at a time; stop it before starting the other.
- **Display seconds in menu bar**: switch the timer and stopwatch
  display between `HH:MM:SS` and `HH:MM`.

Icons from [Lucide](https://lucide.dev) (ISC License).

### Build

Make sure you have `swiftc` and `lipo` in your `PATH`.

```sh
chmod +x build.sh
./build.sh
```

This produces `MenuClock.app` and a DMG file.

To run the self-test:

```sh
./MenuClock.app/Contents/MacOS/MenuClock --selftest
```

### Installation

Move `MenuClock.app` to your `/Applications` folder.

### License

BSD 2-Clause License
