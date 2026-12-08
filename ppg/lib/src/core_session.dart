import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'models.dart';
import 'native.dart';

/// Kinds understood by the core's command and UUID functions.
abstract final class CoreCommand {
  static const int start = 0;
  static const int stop = 1;
  static const int showHeartRate = 2;
}

abstract final class CoreUuid {
  static const int commandService = 0;
  static const int commandWrite = 1;
  static const int dataService = 2;
  static const int dataNotify = 3;
  static const int infoService = 4;
  static const int infoFirmware = 5;
}

abstract final class CoreEventType {
  static const int identified = 1;
  static const int battery = 2;
  static const int discontinuity = 4;
  static const int unsupportedData = 5;
}

class CoreEvent {
  const CoreEvent(this.type, this.code, this.value1, this.value2);

  final int type;
  final int code;
  final int value1;
  final int value2;
}

/// Link-level facts the core knows and the Dart side must not hard-code.
class CoreLink {
  CoreLink._();

  static String uuid(int kind) {
    final library = CoreLibrary.instance;
    final buffer = calloc<Uint8>(64);
    try {
      final length = library.uuid(kind, buffer, 64);
      if (length <= 0) throw StateError('core has no UUID $kind');
      return String.fromCharCodes(buffer.asTypedList(length));
    } finally {
      calloc.free(buffer);
    }
  }

  static bool nameMatches(String name) {
    final library = CoreLibrary.instance;
    final bytes = name.codeUnits;
    final buffer = calloc<Uint8>(bytes.length + 1);
    try {
      buffer.asTypedList(bytes.length).setAll(0, bytes.map((c) => c & 0xFF));
      buffer[bytes.length] = 0;
      return library.nameMatches(buffer) == 1;
    } finally {
      calloc.free(buffer);
    }
  }

  static int get preferredMtu => CoreLibrary.instance.preferredMtu();

  /// Pause between the writes of one command.
  static Duration get commandGap =>
      Duration(milliseconds: CoreLibrary.instance.commandGapMs());

  static String get version {
    final v = CoreLibrary.instance.version();
    return '${(v >> 16) & 0xFF}.${(v >> 8) & 0xFF}.${v & 0xFF}';
  }
}

/// One native session: bytes in, data and events out.
class CoreSession {
  CoreSession() : _library = CoreLibrary.instance {
    _handle = _library.create();
    if (_handle == nullptr) throw StateError('core session not created');
  }

  static const int _sampleCapacity = 256;
  static const int _commandCapacity = 64;

  final CoreLibrary _library;
  late final Pointer<VtpSessionHandle> _handle;
  final Pointer<VtpSample> _samples = calloc<VtpSample>(_sampleCapacity);
  final Pointer<VtpEvent> _event = calloc<VtpEvent>();
  final Pointer<Uint8> _command = calloc<Uint8>(_commandCapacity);
  Pointer<Uint8> _input = calloc<Uint8>(256);
  int _inputCapacity = 256;
  bool _disposed = false;

  /// The writes that make up a command, in order.
  List<Uint8List> command(int kind, [int argument = 0]) {
    final writes = <Uint8List>[];
    for (var step = 0;; step++) {
      final length = _library.command(
          _handle, kind, argument, step, _command, _commandCapacity);
      if (length < 0) throw StateError('command $kind not available');
      if (length == 0) return writes;
      writes.add(Uint8List.fromList(_command.asTypedList(length)));
    }
  }

  void feedFirmware(Uint8List bytes) {
    if (_disposed) return;
    _library.feedFirmware(_handle, _copy(bytes), bytes.length);
  }

  void feedData(Uint8List bytes, int arrivalMicroseconds) {
    if (_disposed || bytes.isEmpty) return;
    _library.feedData(_handle, _copy(bytes), bytes.length, arrivalMicroseconds);
  }

  Pointer<Uint8> _copy(Uint8List bytes) {
    if (bytes.length > _inputCapacity) {
      calloc.free(_input);
      _inputCapacity = bytes.length;
      _input = calloc<Uint8>(_inputCapacity);
    }
    _input.asTypedList(bytes.length).setAll(0, bytes);
    return _input;
  }

  List<CoreEvent> takeEvents() {
    final events = <CoreEvent>[];
    while (!_disposed && _library.nextEvent(_handle, _event) == 1) {
      final e = _event.ref;
      events.add(CoreEvent(e.type, e.code, e.value1, e.value2));
    }
    return events;
  }

  List<PpgSample> takeSamples() {
    final out = <PpgSample>[];
    while (!_disposed) {
      final n = _library.readSamples(_handle, _samples, _sampleCapacity);
      for (var i = 0; i < n; i++) {
        final s = _samples[i];
        Float64List axes(Array<Double> values) =>
            Float64List.fromList([values[0], values[1], values[2]]);
        out.add(PpgSample(
          index: s.index,
          ppg: s.ppg,
          acceleration: axes(s.acceleration),
          rotation: axes(s.rotation),
          magnetic: axes(s.magnetic),
          restart: (s.flags & 2) != 0,
        ));
      }
      if (n < _sampleCapacity) break;
    }
    return out;
  }

  PpgBandInfo bandInfo() {
    final device = calloc<VtpDevice>();
    try {
      if (_library.deviceInfo(_handle, device) != 1) {
        return const PpgBandInfo(firmwareVersion: null, sampleRateHz: 50);
      }
      final d = device.ref;
      final firmware = <int>[];
      for (var i = 0; i < 48 && d.firmware[i] != 0; i++) {
        firmware.add(d.firmware[i]);
      }
      return PpgBandInfo(
        firmwareVersion: String.fromCharCodes(firmware),
        sampleRateHz: d.sampleRateHz,
      );
    } finally {
      calloc.free(device);
    }
  }

  /// Battery charge in percent, null until the band reported it.
  int? battery() {
    final percent = _library.battery(_handle);
    return percent < 0 ? null : percent;
  }

  StreamStats stats() {
    final stats = calloc<VtpStats>();
    try {
      _library.stats(_handle, stats);
      final s = stats.ref;
      return StreamStats(
        samples: s.samples,
        restarts: s.discontinuities,
      );
    } finally {
      calloc.free(stats);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _library.destroy(_handle);
    calloc.free(_samples);
    calloc.free(_event);
    calloc.free(_command);
    calloc.free(_input);
  }
}
