/// VitalTrack PPG SDK: connect to a VitalTrack PPG band and receive PPG,
/// motion and battery state on an even 50 Hz timeline.
///
/// ```dart
/// final sdk = VitalTrackPpg.instance;
/// final bands = await sdk.scan().first;
/// final band = await sdk.connect(bands.first);
/// band.samples.listen((samples) { /* save or show */ });
/// await band.start();
/// ...
/// await band.stop();
/// await band.disconnect();
/// ```
library;

export 'src/models.dart';
export 'src/vitaltrack_ppg.dart' show VitalTrackPpg, PpgConnection;
