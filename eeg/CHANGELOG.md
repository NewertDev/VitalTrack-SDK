## Platform support updates

- macOS (12.0 and later, Apple Silicon and Intel). The example app runs on
  macOS; see the README for the Bluetooth entitlement and usage text.

## 2.0.0

- Stream API simplified (breaking): `StreamNotice` reports stream restarts
  only, and `StreamStats` holds the sample count and restarts.
- Minimum iOS raised to 16.0.

## 0.1.1

- iOS core added (iOS 15.0+).

## 0.1.0

- First release: scan, connect, start/stop; raw EEG, electrode contact,
  band power, motion and battery streams.
- Android, Windows, Linux. iOS follows in the next version.
