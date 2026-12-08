<a id="english"></a>

# VitalTrack PPG SDK (Flutter)

**English** · [한국어](#korean)

A Flutter package that connects to the VitalTrack PPG band and delivers **PPG**, motion
(acceleration, rotation, magnetic field) and the battery level.

- The SDK handles the band connection and the communication. The app calls functions and
  receives data.
- **The app stores the data.** The SDK only provides streams.
- Samples arrive on an even timeline of 50 per second.
- For bands with firmware 2.0.0 or later.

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
  vitaltrack_ppg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: ppg
```

If you received a zip, put the `vitaltrack_ppg` folder next to your project and add it by path.

```yaml
dependencies:
  vitaltrack_ppg:
    path: ../vitaltrack_ppg
```

## Quick start

```dart
import 'package:vitaltrack_ppg/vitaltrack_ppg.dart';

final sdk = VitalTrackPpg.instance;

// 1. Scan: the list of bands found arrives each time it changes (10 s by default).
final bands = await sdk.scan(timeout: const Duration(seconds: 5))
    .firstWhere((list) => list.isNotEmpty);

// 2. Connect
final band = await sdk.connect(bands.first);
print(band.info.firmwareVersion);

// 3. Receive data (the app stores it)
band.samples.listen((samples) {
  for (final s in samples) {
    // s.index: from 0, 50 per second. Time (s) = s.index / 50
    // s.ppg: PPG reading (0 to 65535)
    // s.acceleration / s.rotation / s.magnetic: x, y, z
  }
});
band.battery.listen((percent) { /* battery level (%) */ });

// 4. Start measuring
await band.start();

// 5. Stop and disconnect
final result = await band.stop();
await band.disconnect();
```

A complete example is in `example/` (scan, connect, waveforms, CSV saving).

## Data

| Stream | Content | Rate |
|---|---|---|
| `samples` | `List<PpgSample>`: PPG and motion, measured together | 50 samples per second |
| `battery` | Battery level (%) | About every second while measuring |
| `notices` | Stream restarts (`restarted`), unsupported firmware (`unsupportedData`) | When they happen |
| `state` | `connected` / `disconnected` | On change |

`PpgSample`:

| Field | Content |
|---|---|
| `index` | Position in the stream since `start()`, from 0 |
| `ppg` | PPG reading, 0 to 65535 (arbitrary units); 0 while the band is not worn |
| `acceleration` | x, y, z in m/s² |
| `rotation` | x, y, z in rad/s |
| `magnetic` | x, y, z in µT |
| `restart` | First sample after a break in the stream |

- **Heart rate on the band**: the band does not compute a heart rate. If your app computes
  one, `showHeartRate(bpm)` shows it on the band's display (0 clears it).
- **Stream restart (`restarted`)**: when the band starts measuring again, the stream goes on
  and the first sample after the break is marked `restart`.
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
<string>Bluetooth is used to connect to the PPG device.</string>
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
<string>Bluetooth is used to connect to the PPG device.</string>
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
  `VitalTrackPpg.instance.onOtherDeviceValue`.
- One connection per band. For several bands, call `connect()` for each.

## License

The NEWERT SDK is provided free of charge and may be used to develop apps for both personal and commercial use. Please retain NEWERT's copyright and license notice in your app. You can review the SDK, develop with it and use it personally without a separate agreement. For commercial use, we simply ask that you sign a free SDK usage agreement with NEWERT in writing.

---

<a id="korean"></a>

# VitalTrack PPG SDK (Flutter) (한국어)

[English](#english) · **한국어**

VitalTrack PPG 밴드에 연결해 **PPG**, 움직임(가속도·회전·지자기), 배터리 잔량을 받는
Flutter 패키지입니다.

- 밴드 연결과 통신은 SDK가 합니다. 앱은 함수를 호출하고 데이터를 받기만 하면 됩니다.
- 데이터 **저장은 앱이 합니다.** SDK는 스트림만 제공합니다.
- 샘플은 1초에 50개씩 고른 시간축으로 들어옵니다.
- 펌웨어 2.0.0 이상의 밴드에서 동작합니다.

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
  vitaltrack_ppg:
    git:
      url: https://github.com/NewertDev/VitalTrack-SDK.git
      path: ppg
```

zip으로 받았다면 `vitaltrack_ppg` 폴더를 프로젝트 옆에 두고 경로로 추가합니다.

```yaml
dependencies:
  vitaltrack_ppg:
    path: ../vitaltrack_ppg
```

## 빠른 시작

```dart
import 'package:vitaltrack_ppg/vitaltrack_ppg.dart';

final sdk = VitalTrackPpg.instance;

// 1. 검색: 찾은 밴드 목록이 갱신될 때마다 들어옵니다 (기본 10초).
final bands = await sdk.scan(timeout: const Duration(seconds: 5))
    .firstWhere((list) => list.isNotEmpty);

// 2. 연결
final band = await sdk.connect(bands.first);
print(band.info.firmwareVersion);

// 3. 데이터 받기 (저장은 앱에서)
band.samples.listen((samples) {
  for (final s in samples) {
    // s.index: 0부터 1초에 50씩. 시간(초) = s.index / 50
    // s.ppg: PPG 값 (0~65535)
    // s.acceleration / s.rotation / s.magnetic: x, y, z
  }
});
band.battery.listen((percent) { /* 배터리 잔량 (%) */ });

// 4. 측정 시작
await band.start();

// 5. 정지와 연결 해제
final result = await band.stop();
await band.disconnect();
```

전체 예제는 `example/`에 있습니다(검색, 연결, 파형, CSV 저장).

## 제공 데이터

| 스트림 | 내용 | 주기 |
|---|---|---|
| `samples` | `List<PpgSample>`: 같은 시점에 잰 PPG와 움직임 | 1초 50샘플 |
| `battery` | 배터리 잔량 (%) | 측정 중 약 1초마다 |
| `notices` | 스트림 재시작(`restarted`), 지원하지 않는 펌웨어(`unsupportedData`) | 발생할 때 |
| `state` | `connected` / `disconnected` | 변할 때 |

`PpgSample`:

| 항목 | 내용 |
|---|---|
| `index` | `start()` 이후 스트림에서의 위치, 0부터 |
| `ppg` | PPG 값, 0~65535 (임의 단위). 밴드를 차지 않으면 0 |
| `acceleration` | x, y, z (m/s²) |
| `rotation` | x, y, z (rad/s) |
| `magnetic` | x, y, z (µT) |
| `restart` | 스트림이 끊겼다 이어진 뒤의 첫 샘플 |

- **밴드의 심박수 표시**: 밴드는 심박수를 계산하지 않습니다. 앱에서 계산한 값을 `showHeartRate(bpm)`으로 밴드 화면에 표시할 수 있습니다(0이면 지움).
- **스트림 재시작(`restarted`)**: 밴드가 측정을 다시 시작하면 스트림은 이어지고, 그 뒤 첫 샘플에 `restart`가 표시됩니다.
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
<string>PPG 장비와 연결하는 데 블루투스를 사용합니다.</string>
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
<string>PPG 장비와 연결하는 데 블루투스를 사용합니다.</string>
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
  `VitalTrackPpg.instance.onOtherDeviceValue`로 받으세요.
- 밴드 한 대에 연결 하나입니다. 여러 대는 밴드마다 `connect()`를 호출합니다.

## 라이선스

뉴워트 SDK는 무료로 제공되며, 개인용과 상업용 앱 개발에 사용하실 수 있습니다. 앱에는 뉴워트의 저작권과 라이선스 고지를 남겨 주셔야 합니다. 검토, 개발, 개인 용도 사용은 별도 계약 없이 바로 하실 수 있고, 상업적으로 이용하실 때에는 뉴워트와 무료 SDK 사용계약을 서면으로 체결해 주시면 됩니다.
