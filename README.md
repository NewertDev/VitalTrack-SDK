# Newert VitalTrack SDK

**English** · [한국어](#한국어)

Flutter SDKs for Newert VitalTrack devices, one folder per device.

| SDK | Folder | Package | Platforms |
|---|---|---|---|
| **VitalTrack EEG** — raw EEG (up to 8 channels, 250 Hz), electrode contact, band power, motion, battery | [`eeg/`](eeg/README.md) | `vitaltrack_eeg` | Android, iOS, macOS, Windows, Linux |
| **VitalTrack PPG** — PPG, motion (acceleration, rotation, magnetic field), battery (50 Hz) | [`ppg/`](ppg/README.md) | `vitaltrack_ppg` | Android, iOS, macOS, Windows, Linux |

## Manuals

| Device | User manual (device and app) | SDK developer manual |
|---|---|---|
| VitalTrack EEG | [English](docs/eeg/VitalTrack_EEG_Manual_en.pdf) · [Korean](docs/eeg/VitalTrack_EEG_Manual_ko.pdf) | [English](docs/eeg/VitalTrack_EEG_SDK_Manual_en.pdf) · [Korean](docs/eeg/VitalTrack_EEG_SDK_Manual_ko.pdf) |
| VitalTrack PPG&Motion | [English](docs/ppg/VitalTrack_PPG_Motion_Manual_en.pdf) · [Korean](docs/ppg/VitalTrack_PPG_Motion_Manual_ko.pdf) | [English](docs/ppg/VitalTrack_PPG_SDK_Manual_en.pdf) · [Korean](docs/ppg/VitalTrack_PPG_SDK_Manual_ko.pdf) |

## Installation

Add the package for your device to `pubspec.yaml`, then run `flutter pub get`. The PPG SDK requires band firmware 2.0.0 or later.

### EEG

```yaml
dependencies:
  vitaltrack_eeg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: eeg
```

See the [EEG SDK guide](eeg/README.md) for setup and data streams, or run the [EEG example app](eeg/example/).

### PPG

```yaml
dependencies:
  vitaltrack_ppg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: ppg
```

See the [PPG SDK guide](ppg/README.md) for setup and data streams, or run the [PPG example app](ppg/example/).

**License:** The NEWERT SDK is provided free of charge and may be used to develop apps for both personal and commercial use. Please retain NEWERT's copyright and license notice in your app. You can review the SDK, develop with it and use it personally without a separate agreement. For commercial use, we simply ask that you sign a free SDK usage agreement with NEWERT in writing.

---

# 한국어

Newert VitalTrack 장비에서 데이터를 받는 Flutter SDK 모음입니다. 장비마다 폴더가 하나씩 있습니다.

| SDK | 폴더 | 패키지 | 플랫폼 |
|---|---|---|---|
| **VitalTrack EEG** — 원본(raw) EEG(최대 8채널, 250 Hz), 전극 접촉, 밴드파워, 움직임, 배터리 | [`eeg/`](eeg/README.md) | `vitaltrack_eeg` | Android, iOS, macOS, Windows, Linux |
| **VitalTrack PPG** — PPG, 움직임(가속도·회전·지자기), 배터리 (50 Hz) | [`ppg/`](ppg/README.md) | `vitaltrack_ppg` | Android, iOS, macOS, Windows, Linux |

## 매뉴얼

| 장비 | 사용자 매뉴얼 (장비와 앱) | SDK 개발자 매뉴얼 |
|---|---|---|
| VitalTrack EEG | [한국어](docs/eeg/VitalTrack_EEG_Manual_ko.pdf) · [English](docs/eeg/VitalTrack_EEG_Manual_en.pdf) | [한국어](docs/eeg/VitalTrack_EEG_SDK_Manual_ko.pdf) · [English](docs/eeg/VitalTrack_EEG_SDK_Manual_en.pdf) |
| VitalTrack PPG&Motion | [한국어](docs/ppg/VitalTrack_PPG_Motion_Manual_ko.pdf) · [English](docs/ppg/VitalTrack_PPG_Motion_Manual_en.pdf) | [한국어](docs/ppg/VitalTrack_PPG_SDK_Manual_ko.pdf) · [English](docs/ppg/VitalTrack_PPG_SDK_Manual_en.pdf) |

## 설치 (EEG)

`pubspec.yaml`에 추가하고 `flutter pub get`을 실행합니다.

```yaml
dependencies:
  vitaltrack_eeg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: eeg
```

```dart
import 'package:vitaltrack_eeg/vitaltrack_eeg.dart';

final boards = await VitalTrackEeg.instance.scan().firstWhere((l) => l.isNotEmpty);
final board = await VitalTrackEeg.instance.connect(boards.first);
board.eeg.listen((samples) { /* 원본(raw) EEG (µV) */ });
await board.start(channels: {1, 2, 3, 4});
```

사용법, 제공 데이터, 플랫폼별 권한 설정은 [`eeg/README.md`](eeg/README.md), 실행해 볼 수 있는 앱은
[`eeg/example/`](eeg/example)에 있습니다.

## 설치 (PPG)

```yaml
dependencies:
  vitaltrack_ppg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: ppg
```

```dart
import 'package:vitaltrack_ppg/vitaltrack_ppg.dart';

final bands = await VitalTrackPpg.instance.scan().firstWhere((l) => l.isNotEmpty);
final band = await VitalTrackPpg.instance.connect(bands.first);
band.samples.listen((samples) { /* PPG, 움직임 */ });
await band.start();
```

사용법과 제공 데이터는 [`ppg/README.md`](ppg/README.md), 실행해 볼 수 있는 앱은
[`ppg/example/`](ppg/example)에 있습니다. 펌웨어 2.0.0 이상의 밴드에서 동작합니다.

## 라이선스

뉴워트 SDK는 무료로 제공되며, 개인용과 상업용 앱 개발에 사용하실 수 있습니다. 앱에는 뉴워트의 저작권과 라이선스 고지를 남겨 주셔야 합니다. 검토, 개발, 개인 용도 사용은 별도 계약 없이 바로 하실 수 있고, 상업적으로 이용하실 때에는 뉴워트와 무료 SDK 사용계약을 서면으로 체결해 주시면 됩니다.
