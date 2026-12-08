# VitalTrack SDK example

An app that shows the whole flow: scan → connect → choose channels → start/stop measuring →
save to CSV.

```bash
flutter run
```

- On Android the app asks for the Bluetooth (or location) permission the first time it scans.
- On iOS and macOS the system asks for the Bluetooth permission itself the first time the app
  scans. The macOS app is sandboxed; its entitlements allow Bluetooth
  (`macos/Runner/*.entitlements`).
- The CSV folder is shown at the top of the screen. On Android it is
  `Android/data/<package>/files` (you can copy it to a PC over USB); on other platforms it is
  the Documents folder (on macOS, inside the sandbox:
  `~/Library/Containers/com.newert.vitaltrackEegExample/Data/Documents`).

---

# VitalTrack SDK 예제 (한국어)

검색 → 연결 → 채널 선택 → 측정 시작/정지 → CSV 저장까지 보여 주는 앱입니다.

```bash
flutter run
```

- Android에서는 처음 검색할 때 블루투스(또는 위치) 권한을 묻습니다.
- iOS와 macOS에서는 처음 검색할 때 시스템이 블루투스 권한을 직접 묻습니다. macOS 앱은 샌드박스 안에서 실행되며, 블루투스 권한은 `macos/Runner/*.entitlements`에 들어 있습니다.
- CSV 저장 위치는 화면 위쪽에 표시됩니다. Android는 `Android/data/<패키지>/files`(USB로 PC에서 꺼낼 수 있음), 다른 플랫폼은 문서 폴더입니다(macOS는 샌드박스 안 `~/Library/Containers/com.newert.vitaltrackEegExample/Data/Documents`).
