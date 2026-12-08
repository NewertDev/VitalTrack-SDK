import 'dart:async';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'ble_link.dart';
import 'core_session.dart';
import 'models.dart';

/// Entry point: finds VitalTrack PPG bands and connects to them.
///
/// Use [VitalTrackPpg.instance]: the Bluetooth plugin underneath keeps one
/// scan callback and one notification callback per app, and this object owns
/// both. Notifications of other devices are handed to [onOtherDeviceValue].
class VitalTrackPpg {
  VitalTrackPpg._(this._link) {
    _link.values.listen(_route);
  }

  static VitalTrackPpg? _instance;

  static VitalTrackPpg get instance =>
      _instance ??= VitalTrackPpg._(UniversalBleLink());

  /// An instance on another link (tests, other Bluetooth stacks).
  @visibleForTesting
  factory VitalTrackPpg.withLink(BleLink link) => VitalTrackPpg._(link);

  final BleLink _link;
  final Map<String, PpgConnection> _connections = <String, PpgConnection>{};
  StreamSubscription<FoundDevice>? _scanSubscription;
  Timer? _scanTimer;
  StreamController<List<PpgBand>>? _scanResults;

  /// Notifications from devices that are not VitalTrack PPG connections.
  void Function(String deviceId, String characteristic, Uint8List value)?
      onOtherDeviceValue;

  /// Version of the compiled core.
  static String get coreVersion => CoreLink.version;

  /// Scans for bands for [timeout] and emits the bands found so far,
  /// strongest signal first. Bluetooth permissions must be granted first
  /// (Android 12+: BLUETOOTH_SCAN and BLUETOOTH_CONNECT).
  Stream<List<PpgBand>> scan({Duration timeout = const Duration(seconds: 10)}) {
    stopScan();
    final found = <String, PpgBand>{};
    final controller = StreamController<List<PpgBand>>();
    _scanResults = controller;
    _scanSubscription = _link.scanResults.listen((device) {
      final name = device.name;
      if (name == null || !CoreLink.nameMatches(name)) return;
      found[device.id] = PpgBand(id: device.id, name: name, rssi: device.rssi);
      final bands = found.values.toList()
        ..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));
      if (!controller.isClosed) controller.add(bands);
    });
    _link.startScan().catchError((Object error) {
      if (!controller.isClosed) controller.addError(error);
      stopScan();
    });
    _scanTimer = Timer(timeout, stopScan);
    return controller.stream;
  }

  Future<void> stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    final subscription = _scanSubscription;
    _scanSubscription = null;
    final results = _scanResults;
    _scanResults = null;
    if (subscription == null) return;
    await subscription.cancel();
    await results?.close();
    try {
      await _link.stopScan();
    } on Object {
      // Bluetooth may have gone off; nothing left to stop.
    }
  }

  /// Connects to [band], sets up the link and checks that the band is a
  /// supported VitalTrack PPG band.
  Future<PpgConnection> connect(PpgBand band,
      {Duration timeout = const Duration(seconds: 15)}) async {
    await stopScan();
    final existing = _connections[band.id];
    if (existing != null) return existing;
    final connection = PpgConnection._(_link, band, () {
      _connections.remove(band.id);
    });
    _connections[band.id] = connection;
    try {
      await connection._open(timeout);
    } on Object {
      await connection._close(sendStop: false);
      rethrow;
    }
    return connection;
  }

  void _route(LinkValue value) {
    final connection = _connections[value.deviceId];
    if (connection != null) {
      connection._onValue(value);
    } else {
      onOtherDeviceValue?.call(value.deviceId, value.characteristic, value.value);
    }
  }
}

/// A connected band.
class PpgConnection {
  PpgConnection._(this._link, this.band, this._onClosed);

  final BleLink _link;
  final PpgBand band;
  final void Function() _onClosed;
  final CoreSession _core = CoreSession();
  final Stopwatch _clock = Stopwatch()..start();

  final StreamController<List<PpgSample>> _samples =
      StreamController<List<PpgSample>>.broadcast();
  final StreamController<int> _battery = StreamController<int>.broadcast();
  final StreamController<StreamNotice> _notices =
      StreamController<StreamNotice>.broadcast();
  final StreamController<PpgConnectionState> _state =
      StreamController<PpgConnectionState>.broadcast();

  late final String _commandService;
  late final String _commandWrite;
  late final String _dataNotify;
  bool _writeWithoutResponse = false;
  PpgBandInfo? _info;
  StreamSubscription<bool>? _linkState;
  Future<void> _commandTail = Future<void>.value();
  bool _streaming = false;
  bool _closed = false;

  /// What the band reported about itself.
  PpgBandInfo get info => _info!;

  /// PPG and motion, 50 samples per second, in the chunks they arrive in.
  Stream<List<PpgSample>> get samples => _samples.stream;

  /// Battery charge in percent, when it changes.
  Stream<int> get battery => _battery.stream;

  /// Stream restarts and unsupported firmware.
  Stream<StreamNotice> get notices => _notices.stream;

  Stream<PpgConnectionState> get state => _state.stream;

  /// Last battery charge in percent, null until the band reported one (it
  /// does once a second while measuring).
  int? get lastBattery => _core.battery();

  bool get isStreaming => _streaming;

  StreamStats get stats => _core.stats();

  Future<void> _open(Duration timeout) async {
    _commandService = CoreLink.uuid(CoreUuid.commandService);
    _commandWrite = CoreLink.uuid(CoreUuid.commandWrite);
    _dataNotify = CoreLink.uuid(CoreUuid.dataNotify);
    final dataService = CoreLink.uuid(CoreUuid.dataService);
    final infoService = CoreLink.uuid(CoreUuid.infoService);
    final infoFirmware = CoreLink.uuid(CoreUuid.infoFirmware);

    await _link.connect(band.id, timeout);
    _linkState = _link.connection(band.id).listen((connected) {
      if (!connected) _handleLinkLost();
    });

    final services = await _link.services(band.id);
    LinkService? command;
    LinkService? data;
    LinkService? info;
    for (final service in services) {
      if (service.uuid == _commandService) command = service;
      if (service.uuid == dataService) data = service;
      if (service.uuid == infoService) info = service;
    }
    if (command == null ||
        data == null ||
        !command.characteristics.containsKey(_commandWrite) ||
        !data.characteristics.containsKey(_dataNotify)) {
      throw const VitalTrackException('Not a VitalTrack PPG band.');
    }
    _writeWithoutResponse = command.characteristics[_commandWrite] ?? false;

    try {
      await _link.requestMtu(band.id, CoreLink.preferredMtu);
    } on Object {
      // Not supported everywhere (Linux, iOS negotiate on their own).
    }

    var firmware = Uint8List(0);
    if (info != null && info.characteristics.containsKey(infoFirmware)) {
      try {
        firmware = await _link.read(band.id, infoService, infoFirmware);
      } on Object {
        // Identified below as unreadable.
      }
    }
    _core.feedFirmware(firmware);
    for (final event in _core.takeEvents()) {
      if (event.type == CoreEventType.identified && event.code == 1) {
        throw const VitalTrackException(
            'This band firmware is not supported by this SDK version.');
      }
    }
    _info = _core.bandInfo();

    await _link.notify(band.id, dataService, _dataNotify);
    _state.add(PpgConnectionState.connected);
  }

  /// Starts measuring. [PpgSample.index] starts at 0.
  Future<void> start() async {
    _checkOpen();
    if (_streaming) throw const VitalTrackException('Already measuring.');
    _streaming = true;
    try {
      await _run(CoreCommand.start);
    } on Object {
      _streaming = false;
      rethrow;
    }
  }

  /// Stops measuring.
  Future<StopResult> stop() async {
    _checkOpen();
    if (_streaming) {
      await _run(CoreCommand.stop);
      _streaming = false;
    }
    return StopResult(sampleCount: _core.stats().samples);
  }

  /// Shows a heart rate (1 to 255 beats per minute) on the band's display;
  /// 0 clears it. The band does not compute one itself.
  Future<void> showHeartRate(int beatsPerMinute) {
    _checkOpen();
    if (beatsPerMinute < 0 || beatsPerMinute > 255) {
      throw ArgumentError.value(beatsPerMinute, 'beatsPerMinute', 'must be 0 to 255');
    }
    return _run(CoreCommand.showHeartRate, beatsPerMinute);
  }

  /// Stops measuring if needed and disconnects.
  Future<void> disconnect() => _close(sendStop: true);

  Future<void> _close({required bool sendStop}) async {
    if (_closed) return;
    if (sendStop && _streaming) {
      try {
        await stop();
      } on Object {
        // Disconnecting anyway.
      }
    }
    _closed = true;
    _onClosed();
    await _linkState?.cancel();
    try {
      await _link.disconnect(band.id);
    } on Object {
      // Already gone.
    }
    _streaming = false;
    _state.add(PpgConnectionState.disconnected);
    _core.dispose();
    for (final controller in <StreamController<Object?>>[
      _samples, _battery, _notices, _state
    ]) {
      await controller.close();
    }
  }

  void _handleLinkLost() {
    if (_closed) return;
    _streaming = false;
    _close(sendStop: false);
  }

  void _checkOpen() {
    if (_closed) throw const VitalTrackException('The connection is closed.');
  }

  /// Sends the writes of a command in order; commands never interleave.
  Future<void> _run(int kind, [int argument = 0]) {
    final done = Completer<void>();
    _commandTail = _commandTail.then((_) async {
      try {
        if (_closed) throw const VitalTrackException('The connection is closed.');
        final writes = _core.command(kind, argument);
        for (var i = 0; i < writes.length; i++) {
          if (i > 0) await Future<void>.delayed(CoreLink.commandGap);
          if (_closed) throw const VitalTrackException('Connection lost.');
          await _link.write(band.id, _commandService, _commandWrite, writes[i],
              _writeWithoutResponse);
        }
        done.complete();
      } on Object catch (error, stackTrace) {
        done.completeError(error, stackTrace);
      }
    });
    return done.future;
  }

  void _onValue(LinkValue value) {
    if (_closed || value.characteristic != _dataNotify) return;
    _core.feedData(value.value, _clock.elapsedMicroseconds);
    final samples = _core.takeSamples();
    if (samples.isNotEmpty) _samples.add(samples);
    for (final event in _core.takeEvents()) {
      switch (event.type) {
        case CoreEventType.battery:
          _battery.add(event.value1);
        case CoreEventType.discontinuity:
          _notices.add(const StreamNotice(StreamNoticeKind.restarted));
        case CoreEventType.unsupportedData:
          _notices.add(const StreamNotice(StreamNoticeKind.unsupportedData));
      }
    }
  }
}
