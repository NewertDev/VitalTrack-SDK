<a id="english"></a>

# VitalTrack EEG SDK (Flutter)

**English** · [한국어](#korean)

A Flutter package that connects to the VitalTrack EEG board and delivers **raw EEG**,
electrode contact, band power, motion (accelerometer and gyroscope) and battery state.

- The SDK handles the board connection, the communication and the signal processing. The app
  calls functions and receives data.
- **The app stores the data.** The SDK only provides streams.
- The EEG you receive is the raw signal of each channel, in microvolts.

| Platform | Support |
|---|---|
| Android | 7.0 (API 24) or later, arm64-v8a / armeabi-v7a / x86_64 |
| iOS | 16.0 or later |
| macOS | 12.0 or later, Apple Silicon / Intel |
| Windows | 10 or later, x64 |
| Linux | x64, glibc 2.34 or later (Ubuntu 22.04 or later), BlueZ |

## Installation

Add the package to `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  vitaltrack_eeg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: eeg
```

If you received a zip, put the `vitaltrack_eeg` folder next to your project and add it by path.

```yaml
dependencies:
  vitaltrack_eeg:
    path: ../vitaltrack_eeg
```

## Quick start

```dart
import 'package:vitaltrack_eeg/vitaltrack_eeg.dart';

final sdk = VitalTrackEeg.instance;

// 1. Scan: the list of boards found arrives each time it changes (10 s by default).
final boards = await sdk.scan(timeout: const Duration(seconds: 5))
    .firstWhere((list) => list.isNotEmpty);

// 2. Connect
final board = await sdk.connect(boards.first);
print(board.info.firmwareVersion);

// 3. Receive data (the app stores it)
board.eeg.listen((samples) {
  for (final s in samples) {
    // s.index: from 0, 250 per second. Time (s) = s.index / 250
    // s.microvolts[0..7]: raw EEG of channels 1-8 (µV). Unused channels are 0
  }
});
board.contact.listen((states) { /* every second, a ContactState per channel */ });
board.bandPower.listen((bands) {
  final alpha = bands.percent(1, EegBand.alpha); // alpha share of channel 1 (%)
});

// 4. Start measuring (channel numbers 1-8)
await board.start(channels: {1, 2, 3, 4});

// 5. Stop and disconnect
final result = await board.stop();
await board.disconnect();
```

A complete example is in `example/` (scan, connect, channel selection, waveforms, CSV saving).

## Data

| Stream | Content | Rate |
|---|---|---|
| `eeg` | `List<EegSample>`: raw EEG, 8 channels (µV) | In the batches the board sends (about 5 samples; 250 samples per second) |
| `contact` | 8 × `ContactState`: `good`, `weak`, `detached`, `waiting` (not judged yet), `unused` | 1 s |
| `bandPower` | `BandPowerUpdate`: relative δ θ α β γ share per channel (%), last 8 s | 1 s |
| `motion` | `List<MotionSample>`: acceleration (g) and rotation (°/s), with the position on the EEG timeline | About 104 Hz |
| `battery` | `BatteryState`: level (%), voltage (mV), power (battery / USB charging / USB charged) | On change, at least every 30 s |
| `notices` | Stream restarts (`restarted`) | When they happen |
| `state` | `connected` / `disconnected` | On change |

- **Contact** is estimated from the signal; it is not an impedance measurement.
- **Stream restart (`restarted`)**: when the connection comes back after more than 10 s,
  the stream starts over.
- **Disconnection**: when `state` reports `disconnected`, the connection object is closed.
  Connect again with `connect()`.

## Platform setup

### Android

Add the permissions to `android/app/src/main/AndroidManifest.xml` and request the runtime
permissions before scanning (for example with the `permission_handler` package; see the
example app).

```xml
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
```

### iOS

Add a Bluetooth usage description to `ios/Runner/Info.plist`.

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Bluetooth is used to connect to the EEG device.</string>
```

### macOS

Add the Bluetooth entitlement to both `macos/Runner/DebugProfile.entitlements` and
`macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.device.bluetooth</key>
<true/>
```

and a Bluetooth usage description to `macos/Runner/Info.plist`:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Bluetooth is used to connect to the EEG device.</string>
```

The deployment target must be macOS 12.0 or later (`platform :osx, '12.0'` in `macos/Podfile`).

### Linux

BlueZ must be running (`systemctl status bluetooth`), and the user account must be allowed to
use Bluetooth (on some distributions, the `bluetooth` group).

### Windows

No extra setup. A Bluetooth LE adapter is required.

## Notes

- The SDK uses the Bluetooth plugin `universal_ble` and takes over its scan and notification
  callbacks. If your app also talks to other BLE devices, receive their notifications through
  `VitalTrackEeg.instance.onOtherDeviceValue`.
- One connection per board. For several boards, call `connect()` for each.

## License

The NEWERT SDK is provided free of charge and may be used to develop apps for both personal and commercial use. Please retain NEWERT's copyright and license notice in your app. You can review the SDK, develop with it and use it personally without a separate agreement. For commercial use, we simply ask that you sign a free SDK usage agreement with NEWERT in writing.

---

<a id="korean"></a>

# VitalTrack EEG SDK (Flutter) (한국어)

[English](#english) · **한국어**

VitalTrack EEG 보드에 연결해 **원본(raw) EEG**, 전극 접촉 상태, 밴드파워,
움직임(가속도·자이로), 배터리 상태를 받는 Flutter 패키지입니다.

- 보드 연결, 통신, 신호 처리는 SDK가 합니다. 앱은 함수를 호출하고 데이터를 받기만 하면 됩니다.
- 데이터 **저장은 앱이 합니다.** SDK는 스트림만 제공합니다.
- 제공되는 EEG는 채널별 원본(raw) 신호이며 단위는 µV입니다.

| 플랫폼 | 지원 |
|---|---|
| Android | 7.0 (API 24) 이상, arm64-v8a / armeabi-v7a / x86_64 |
| iOS | 16.0 이상 |
| macOS | 12.0 이상, Apple Silicon / Intel |
| Windows | 10 이상, x64 |
| Linux | x64, glibc 2.34 이상 (Ubuntu 22.04 이상), BlueZ |

## 설치

`pubspec.yaml`에 추가하고 `flutter pub get`을 실행합니다.

```yaml
dependencies:
  vitaltrack_eeg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: eeg
```

zip으로 받았다면 `vitaltrack_eeg` 폴더를 프로젝트 옆에 두고 경로로 추가합니다.

```yaml
dependencies:
  vitaltrack_eeg:
    path: ../vitaltrack_eeg
```

## 빠른 시작

```dart
import 'package:vitaltrack_eeg/vitaltrack_eeg.dart';

final sdk = VitalTrackEeg.instance;

// 1. 검색: 찾은 보드 목록이 갱신될 때마다 들어옵니다 (기본 10초).
final boards = await sdk.scan(timeout: const Duration(seconds: 5))
    .firstWhere((list) => list.isNotEmpty);

// 2. 연결
final board = await sdk.connect(boards.first);
print(board.info.firmwareVersion);

// 3. 데이터 받기 (저장은 앱에서)
board.eeg.listen((samples) {
  for (final s in samples) {
    // s.index: 0부터 1초에 250씩. 시간(초) = s.index / 250
    // s.microvolts[0..7]: 채널 1~8의 원본(raw) EEG (µV). 쓰지 않는 채널은 0
  }
});
board.contact.listen((states) { /* 1초마다, 채널별 ContactState */ });
board.bandPower.listen((bands) {
  final alpha = bands.percent(1, EegBand.alpha); // 채널 1 알파 비율(%)
});

// 4. 측정 시작 (사용할 채널 번호 1~8)
await board.start(channels: {1, 2, 3, 4});

// 5. 정지와 연결 해제
final result = await board.stop();
await board.disconnect();
```

전체 예제는 `example/`에 있습니다(검색, 연결, 채널 선택, 파형, CSV 저장).

## 제공 데이터

| 스트림 | 내용 | 주기 |
|---|---|---|
| `eeg` | `List<EegSample>`: 원본(raw) EEG 8채널 (µV) | 보드가 보내는 묶음 단위 (약 5샘플, 1초 250샘플) |
| `contact` | `List<ContactState>` 8개: `good`(정상), `weak`(약함), `detached`(부착 안됨), `waiting`(판정 전), `unused`(사용 안 함) | 1초 |
| `bandPower` | `BandPowerUpdate`: 채널별 δ θ α β γ 상대 비율 (%), 최근 8초 | 1초 |
| `motion` | `List<MotionSample>`: 가속도(g)·회전(°/s), EEG 시간축 위치 포함 | 약 104 Hz |
| `battery` | `BatteryState`: 잔량(%), 전압(mV), 전원(배터리/USB 충전 중/USB 충전 완료) | 변할 때, 최소 30초마다 |
| `notices` | 스트림 재시작(`restarted`) | 발생할 때 |
| `state` | `connected` / `disconnected` | 변할 때 |

- **접촉 상태**는 신호를 보고 판정한 추정값이며 임피던스 측정이 아닙니다.
- **스트림 재시작(`restarted`)**: 연결이 10초 넘게 끊겼다 이어지면 스트림을 처음부터 다시 시작합니다.
- **연결 끊김**: `state`에 `disconnected`가 오면 연결 객체는 닫힙니다. 다시 `connect()`로 연결하세요.

## 플랫폼별 준비

### Android

`android/app/src/main/AndroidManifest.xml`에 권한을 넣고, 검색 전에 실행 중 권한을 요청하세요
(예: `permission_handler` 패키지, 예제 앱 참고).

```xml
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
```

### iOS

`ios/Runner/Info.plist`에 블루투스 사용 문구를 넣습니다.

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>EEG 장비와 연결하는 데 블루투스를 사용합니다.</string>
```

### macOS

`macos/Runner/DebugProfile.entitlements`와 `macos/Runner/Release.entitlements` 두 파일에
블루투스 권한을 넣습니다.

```xml
<key>com.apple.security.device.bluetooth</key>
<true/>
```

`macos/Runner/Info.plist`에 블루투스 사용 문구를 넣습니다.

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>EEG 장비와 연결하는 데 블루투스를 사용합니다.</string>
```

배포 대상은 macOS 12.0 이상이어야 합니다(`macos/Podfile`의 `platform :osx, '12.0'`).

### Linux

BlueZ가 실행 중이어야 합니다(`systemctl status bluetooth`). 사용자 계정이 블루투스를
쓸 수 있어야 합니다(배포판에 따라 `bluetooth` 그룹).

### Windows

추가 설정이 없습니다. 블루투스 LE를 지원하는 어댑터가 필요합니다.

## 알아 둘 점

- SDK는 Bluetooth 플러그인 `universal_ble`을 사용하며, 이 플러그인의 검색·알림 콜백을
  SDK가 차지합니다. 앱에서 다른 BLE 장비도 다룬다면 그 장비의 알림은
  `VitalTrackEeg.instance.onOtherDeviceValue`로 받으세요.
- 보드 한 대에 연결 하나입니다. 여러 대는 보드마다 `connect()`를 호출합니다.

## 라이선스

뉴워트 SDK는 무료로 제공되며, 개인용과 상업용 앱 개발에 사용하실 수 있습니다. 앱에는 뉴워트의 저작권과 라이선스 고지를 남겨 주셔야 합니다. 검토, 개발, 개인 용도 사용은 별도 계약 없이 바로 하실 수 있고, 상업적으로 이용하실 때에는 뉴워트와 무료 SDK 사용계약을 서면으로 체결해 주시면 됩니다.
