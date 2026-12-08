// VitalTrack PPG SDK example: scan, connect, measure PPG and motion on the
// 50 Hz timeline, and save it to a CSV file yourself.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vitaltrack_ppg/vitaltrack_ppg.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VitalTrack PPG SDK 예제',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF24306B)),
      home: const ExampleHome(),
    );
  }
}

class ExampleHome extends StatefulWidget {
  const ExampleHome({super.key});

  @override
  State<ExampleHome> createState() => _ExampleHomeState();
}

class _ExampleHomeState extends State<ExampleHome> {
  static const int _plotSamples = 50 * 10;
  static const List<Color> _axisColors = <Color>[
    Color(0xFFC2414D),
    Color(0xFF0F9D8A),
    Color(0xFF24306B),
  ];

  final VitalTrackPpg _sdk = VitalTrackPpg.instance;
  final List<PpgSample> _recorded = <PpgSample>[];
  // The last 10 s: PPG, then x, y, z of each motion sensor.
  final List<List<double>> _ppg = <List<double>>[<double>[]];
  final List<List<double>> _acceleration =
      List<List<double>>.generate(3, (_) => <double>[]);
  final List<List<double>> _rotation =
      List<List<double>>.generate(3, (_) => <double>[]);
  final List<List<double>> _magnetic =
      List<List<double>>.generate(3, (_) => <double>[]);

  List<PpgBand> _bands = const <PpgBand>[];
  StreamSubscription<List<PpgBand>>? _scan;
  PpgConnection? _connection;
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  int? _battery;
  int _samples = 0;
  bool _measuring = false;
  String _status = '밴드를 검색하세요.';

  Future<void> _startScan() async {
    try {
      await _requestPermissions();
    } on Object catch (error) {
      setState(() => _status = '권한이 필요합니다: $error');
      return;
    }
    setState(() {
      _bands = const <PpgBand>[];
      _status = '검색 중…';
    });
    await _scan?.cancel();
    _scan = _sdk
        .scan(timeout: const Duration(seconds: 8))
        .listen(
          (bands) => setState(() => _bands = bands),
          onError: (Object error) => setState(() => _status = '검색 실패: $error'),
          onDone: () => setState(() => _status = '검색 끝 (${_bands.length}대)'),
        );
  }

  /// Android 12+: scan and connect; older Android: location. Other
  /// platforms ask on first use.
  Future<void> _requestPermissions() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final statuses = await <Permission>[
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
    final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? false;
    final connectOk = statuses[Permission.bluetoothConnect]?.isGranted ?? false;
    final locationOk =
        statuses[Permission.locationWhenInUse]?.isGranted ?? false;
    if (!(scanOk && connectOk) && !locationOk) {
      throw const VitalTrackException('Bluetooth');
    }
  }

  Future<void> _connect(PpgBand band) async {
    setState(() => _status = '${band.name} 연결 중…');
    try {
      final connection = await _sdk.connect(band);
      _subscriptions
        ..add(connection.samples.listen(_onSamples))
        ..add(connection.battery.listen((b) => setState(() => _battery = b)))
        ..add(
          connection.notices.listen((notice) {
            setState(
              () => _status = switch (notice.kind) {
                StreamNoticeKind.restarted => '밴드가 측정을 다시 시작했습니다.',
                StreamNoticeKind.unsupportedData => '이 SDK가 읽지 못하는 펌웨어입니다.',
              },
            );
          }),
        )
        ..add(
          connection.state.listen((state) {
            if (state == PpgConnectionState.disconnected) _onDisconnected();
          }),
        );
      setState(() {
        _connection = connection;
        _battery = connection.lastBattery;
        _status =
            '연결됨: ${band.name}'
            '${connection.info.firmwareVersion == null ? '' : ' (펌웨어 ${connection.info.firmwareVersion})'}';
      });
    } on Object catch (error) {
      setState(() => _status = '연결 실패: $error');
    }
  }

  void _onSamples(List<PpgSample> samples) {
    void push(List<double> series, double value) {
      series.add(value);
      if (series.length > _plotSamples) series.removeAt(0);
    }

    _recorded.addAll(samples);
    for (final sample in samples) {
      push(_ppg[0], sample.ppg);
      for (var axis = 0; axis < 3; axis++) {
        push(_acceleration[axis], sample.acceleration[axis]);
        push(_rotation[axis], sample.rotation[axis]);
        push(_magnetic[axis], sample.magnetic[axis]);
      }
    }
    setState(() => _samples += samples.length);
  }

  Future<void> _start() async {
    final connection = _connection;
    if (connection == null) return;
    try {
      _recorded.clear();
      for (final series in <List<double>>[
        ..._ppg,
        ..._acceleration,
        ..._rotation,
        ..._magnetic,
      ]) {
        series.clear();
      }
      await connection.start();
      setState(() {
        _samples = 0;
        _measuring = true;
        _status = '측정 중';
      });
    } on Object catch (error) {
      setState(() => _status = '시작 실패: $error');
    }
  }

  Future<void> _stop() async {
    final connection = _connection;
    if (connection == null) return;
    try {
      final result = await connection.stop();
      setState(() {
        _measuring = false;
        _status = '정지: ${result.sampleCount}개 (${(result.sampleCount / 50).toStringAsFixed(1)}초)';
      });
    } on Object catch (error) {
      setState(() => _status = '정지 실패: $error');
    }
  }

  /// Saving is the app's job: here, the samples as CSV.
  Future<void> _save() async {
    if (_recorded.isEmpty) return;
    // Android: the app's folder under Android/data, which a PC can read over
    // USB (adb pull). Elsewhere: the documents folder.
    final directory =
        (!kIsWeb && Platform.isAndroid
            ? await getExternalStorageDirectory()
            : null) ??
        await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}${Platform.pathSeparator}'
      'vitaltrack_ppg_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    final buffer = StringBuffer(
      'index,time_s,ppg,'
      'acc_x_ms2,acc_y_ms2,acc_z_ms2,'
      'gyro_x_rads,gyro_y_rads,gyro_z_rads,'
      'mag_x_ut,mag_y_ut,mag_z_ut\n',
    );
    for (final s in _recorded) {
      buffer
        ..write(s.index)
        ..write(',')
        ..write((s.index / 50).toStringAsFixed(2))
        ..write(',')
        ..write(s.ppg.toStringAsFixed(3));
      for (final axes in <List<double>>[
        s.acceleration,
        s.rotation,
        s.magnetic,
      ]) {
        for (final v in axes) {
          buffer
            ..write(',')
            ..write(v.toStringAsFixed(3));
        }
      }
      buffer.write('\n');
    }
    await file.writeAsString(buffer.toString());
    setState(() => _status = '저장: ${file.path}');
  }

  Future<void> _disconnect() async {
    await _connection?.disconnect();
  }

  void _onDisconnected() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
    setState(() {
      _connection = null;
      _measuring = false;
      _status = '연결 끊김';
    });
  }

  @override
  void dispose() {
    _scan?.cancel();
    _connection?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = _connection;
    return Scaffold(
      appBar: AppBar(
        title: Text('VitalTrack PPG SDK ${VitalTrackPpg.coreVersion}'),
        actions: [
          if (_battery != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(child: Text('배터리 $_battery%')),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_status),
            const SizedBox(height: 8),
            if (connection == null) ...[
              FilledButton(onPressed: _startScan, child: const Text('검색')),
              for (final band in _bands)
                ListTile(
                  title: Text(band.name),
                  subtitle: Text('${band.id} · ${band.rssi ?? '-'} dBm'),
                  onTap: () => _connect(band),
                ),
            ] else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _measuring ? null : _start,
                    child: const Text('시작'),
                  ),
                  FilledButton.tonal(
                    onPressed: _measuring ? _stop : null,
                    child: const Text('정지'),
                  ),
                  OutlinedButton(
                    onPressed: _measuring || _recorded.isEmpty ? null : _save,
                    child: const Text('CSV 저장'),
                  ),
                  OutlinedButton(
                    onPressed: _disconnect,
                    child: const Text('연결 해제'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '샘플 $_samples개 (${(_samples / 50).toStringAsFixed(1)}초)',
              ),
              const SizedBox(height: 8),
              Expanded(flex: 3, child: _lane('PPG', 'a.u.', _ppg, 50, 0)),
              const Divider(height: 8),
              Expanded(
                flex: 2,
                child: _lane('가속도', 'm/s²', _acceleration, 1, 2),
              ),
              Expanded(flex: 2, child: _lane('각속도', 'rad/s', _rotation, 0.2, 2)),
              Expanded(flex: 2, child: _lane('지자기', 'µT', _magnetic, 5, 1)),
            ],
          ],
        ),
      ),
    );
  }

  /// One or more series in a lane, each drawn around its own mean so an
  /// offset (the PPG level, gravity) does not flatten the trace.
  Widget _lane(
    String title,
    String unit,
    List<List<double>> series,
    double minimumRange,
    int digits,
  ) {
    final (centers, halfRange) = _laneScale(series, minimumRange);
    String latest(int k) =>
        series[k].isEmpty ? '-' : series[k].last.toStringAsFixed(digits);
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$title ($unit)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    for (var k = 0; k < series.length; k++)
                      TextSpan(
                        text: series.length == 1
                            ? latest(k)
                            : '${const ['x', 'y', 'z'][k]} ${latest(k)} ',
                        style: TextStyle(color: _axisColors[k]),
                      ),
                  ],
                ),
                style: const TextStyle(fontSize: 11),
              ),
              Text(
                '±${halfRange.toStringAsFixed(halfRange < 10 ? 1 : 0)}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        Expanded(
          child: CustomPaint(
            painter: _LanePainter(
              series,
              _axisColors,
              capacity: _plotSamples,
              centers: centers,
              halfRange: halfRange,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }

  /// The mean of each series and one half range that fits them all.
  (List<double>, double) _laneScale(
    List<List<double>> series,
    double minimumRange,
  ) {
    final centers = <double>[];
    var range = minimumRange;
    for (final values in series) {
      if (values.isEmpty) {
        centers.add(0);
        continue;
      }
      final mean = values.reduce((a, b) => a + b) / values.length;
      centers.add(mean);
      for (final v in values) {
        range = math.max(range, (v - mean).abs());
      }
    }
    return (centers, range * 1.1);
  }
}

/// The last few seconds of one or more series, each [centers] +- [halfRange].
class _LanePainter extends CustomPainter {
  _LanePainter(
    this.series,
    this.colors, {
    required this.capacity,
    required this.centers,
    required this.halfRange,
  });

  /// Grow in place as samples arrive, so every frame repaints.
  final List<List<double>> series;
  final List<Color> colors;

  /// Points across the full width.
  final int capacity;
  final List<double> centers;
  final double halfRange;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / capacity;
    for (var k = 0; k < series.length; k++) {
      final values = series[k];
      if (values.length < 2) continue;
      final paint = Paint()
        ..color = colors[k % colors.length]
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final scaled = ((values[i] - centers[k]) / halfRange).clamp(-1.0, 1.0);
        final y = size.height / 2 - scaled * size.height / 2;
        if (i == 0) {
          path.moveTo(i * step, y);
        } else {
          path.lineTo(i * step, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_LanePainter old) => true;
}
