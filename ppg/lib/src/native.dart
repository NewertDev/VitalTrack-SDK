// Bindings to the compiled VitalTrack PPG core (vitaltrack_ppg_core.h).
import 'dart:ffi';
import 'dart:io';

final class VtpEvent extends Struct {
  @Int32()
  external int type;
  @Int32()
  external int code;
  @Int64()
  external int value1;
  @Int64()
  external int value2;
}

final class VtpSample extends Struct {
  @Uint64()
  external int index;
  @Uint32()
  external int flags;
  @Uint32()
  external int reserved;
  @Double()
  external double ppg;
  @Array(3)
  external Array<Double> acceleration;
  @Array(3)
  external Array<Double> rotation;
  @Array(3)
  external Array<Double> magnetic;
}

final class VtpDevice extends Struct {
  @Int32()
  external int sampleRateHz;
  @Int32()
  external int supported;
  @Array(48)
  external Array<Uint8> firmware;
}

final class VtpStats extends Struct {
  @Uint64()
  external int samples;
  @Uint64()
  external int reserved1;
  @Uint64()
  external int reserved2;
  @Uint64()
  external int reserved3;
  @Uint64()
  external int discontinuities;
  @Uint64()
  external int discardedPackets;
  @Uint64()
  external int droppedOutputs;
}

final class VtpSessionHandle extends Opaque {}

/// The library's functions, resolved once.
class CoreLibrary {
  CoreLibrary._(DynamicLibrary library)
      : version = library.lookupFunction<Uint32 Function(), int Function()>(
            'vtp_version'),
        uuid = library.lookupFunction<
            Int32 Function(Int32, Pointer<Uint8>, Int32),
            int Function(int, Pointer<Uint8>, int)>('vtp_uuid'),
        nameMatches = library.lookupFunction<Int32 Function(Pointer<Uint8>),
            int Function(Pointer<Uint8>)>('vtp_name_matches'),
        preferredMtu = library.lookupFunction<Int32 Function(), int Function()>(
            'vtp_preferred_mtu'),
        commandGapMs = library.lookupFunction<Int32 Function(), int Function()>(
            'vtp_command_gap_ms'),
        create = library.lookupFunction<Pointer<VtpSessionHandle> Function(),
            Pointer<VtpSessionHandle> Function()>('vtp_session_create'),
        destroy = library.lookupFunction<
            Void Function(Pointer<VtpSessionHandle>),
            void Function(Pointer<VtpSessionHandle>)>('vtp_session_destroy'),
        command = library.lookupFunction<
            Int32 Function(Pointer<VtpSessionHandle>, Int32, Uint32, Int32,
                Pointer<Uint8>, Int32),
            int Function(Pointer<VtpSessionHandle>, int, int, int,
                Pointer<Uint8>, int)>('vtp_command'),
        feedFirmware = library.lookupFunction<
            Void Function(Pointer<VtpSessionHandle>, Pointer<Uint8>, Int32),
            void Function(Pointer<VtpSessionHandle>, Pointer<Uint8>,
                int)>('vtp_feed_firmware'),
        feedData = library.lookupFunction<
            Void Function(
                Pointer<VtpSessionHandle>, Pointer<Uint8>, Int32, Int64),
            void Function(Pointer<VtpSessionHandle>, Pointer<Uint8>, int,
                int)>('vtp_feed_data'),
        nextEvent = library.lookupFunction<
            Int32 Function(Pointer<VtpSessionHandle>, Pointer<VtpEvent>),
            int Function(Pointer<VtpSessionHandle>,
                Pointer<VtpEvent>)>('vtp_next_event'),
        readSamples = library.lookupFunction<
            Int32 Function(Pointer<VtpSessionHandle>, Pointer<VtpSample>, Int32),
            int Function(Pointer<VtpSessionHandle>, Pointer<VtpSample>,
                int)>('vtp_read_samples'),
        deviceInfo = library.lookupFunction<
            Int32 Function(Pointer<VtpSessionHandle>, Pointer<VtpDevice>),
            int Function(Pointer<VtpSessionHandle>,
                Pointer<VtpDevice>)>('vtp_device_info'),
        battery = library.lookupFunction<
            Int32 Function(Pointer<VtpSessionHandle>),
            int Function(Pointer<VtpSessionHandle>)>('vtp_battery'),
        stats = library.lookupFunction<
            Void Function(Pointer<VtpSessionHandle>, Pointer<VtpStats>),
            void Function(
                Pointer<VtpSessionHandle>, Pointer<VtpStats>)>('vtp_get_stats');

  /// Where the library is loaded from; tests point it at a local build.
  static String? overridePath;

  static CoreLibrary? _instance;

  static CoreLibrary get instance => _instance ??= CoreLibrary._(_open());

  static DynamicLibrary _open() {
    final path = overridePath;
    if (path != null) return DynamicLibrary.open(path);
    if (Platform.isAndroid || Platform.isLinux) {
      return DynamicLibrary.open('libvitaltrack_ppg_core.so');
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open('vitaltrack_ppg_core.dll');
    }
    if (Platform.isIOS || Platform.isMacOS) {
      return DynamicLibrary.open(
          'VitalTrackPpgCore.framework/VitalTrackPpgCore');
    }
    throw UnsupportedError(
        'VitalTrack PPG SDK does not support ${Platform.operatingSystem}.');
  }

  final int Function() version;
  final int Function(int, Pointer<Uint8>, int) uuid;
  final int Function(Pointer<Uint8>) nameMatches;
  final int Function() preferredMtu;
  final int Function() commandGapMs;
  final Pointer<VtpSessionHandle> Function() create;
  final void Function(Pointer<VtpSessionHandle>) destroy;
  final int Function(
      Pointer<VtpSessionHandle>, int, int, int, Pointer<Uint8>, int) command;
  final void Function(Pointer<VtpSessionHandle>, Pointer<Uint8>, int)
      feedFirmware;
  final void Function(Pointer<VtpSessionHandle>, Pointer<Uint8>, int, int)
      feedData;
  final int Function(Pointer<VtpSessionHandle>, Pointer<VtpEvent>) nextEvent;
  final int Function(Pointer<VtpSessionHandle>, Pointer<VtpSample>, int)
      readSamples;
  final int Function(Pointer<VtpSessionHandle>, Pointer<VtpDevice>) deviceInfo;
  final int Function(Pointer<VtpSessionHandle>) battery;
  final void Function(Pointer<VtpSessionHandle>, Pointer<VtpStats>) stats;
}
