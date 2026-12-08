import 'dart:typed_data';

/// A VitalTrack PPG band found by [VitalTrackPpg.scan].
class PpgBand {
  const PpgBand({required this.id, required this.name, this.rssi});

  /// Platform identifier used to connect (MAC address or system UUID).
  final String id;

  /// Advertised name, for example `VitalTrack(1A2B)`.
  final String name;

  /// Signal strength in dBm when the platform reports it.
  final int? rssi;

  @override
  String toString() => 'PpgBand($name, $id, rssi: $rssi)';
}

/// What a connected band reported about itself.
class PpgBandInfo {
  const PpgBandInfo({required this.firmwareVersion, required this.sampleRateHz});

  /// Firmware version, null when the band did not let it be read.
  final String? firmwareVersion;

  /// Samples per second (50).
  final int sampleRateHz;
}

/// One sample of the band: PPG and the motion sensors, taken together.
class PpgSample {
  const PpgSample({
    required this.index,
    required this.ppg,
    required this.acceleration,
    required this.rotation,
    required this.magnetic,
    required this.restart,
  });

  /// Position in the stream since [PpgConnection.start], 0-based. At 50
  /// samples per second, `index / 50` is the time in seconds.
  final int index;

  /// The band's PPG reading (green light, 0 to 65535, arbitrary units). 0
  /// while the band is not worn.
  final double ppg;

  /// x, y, z acceleration in m/s² (sensor axes).
  final Float64List acceleration;

  /// x, y, z rotation rate in rad/s (sensor axes).
  final Float64List rotation;

  /// x, y, z magnetic field in µT (sensor axes).
  final Float64List magnetic;

  /// First sample after a break in the stream (see [StreamNotice]).
  final bool restart;
}

enum StreamNoticeKind {
  /// The band started measuring again; the stream goes on.
  restarted,

  /// The band sends data this SDK version does not read (older firmware).
  unsupportedData,
}

class StreamNotice {
  const StreamNotice(this.kind);

  final StreamNoticeKind kind;
}

/// Result of [PpgConnection.stop].
class StopResult {
  const StopResult({required this.sampleCount});

  /// Samples delivered in this stream.
  final int sampleCount;
}

class StreamStats {
  const StreamStats({
    required this.samples,
    required this.restarts,
  });

  /// Samples delivered.
  final int samples;

  /// Times the band started measuring again within the stream.
  final int restarts;
}

enum PpgConnectionState { connected, disconnected }

class VitalTrackException implements Exception {
  const VitalTrackException(this.message);

  final String message;

  @override
  String toString() => 'VitalTrackException: $message';
}
