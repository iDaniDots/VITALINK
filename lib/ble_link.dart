import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

const vitalinkService = '7b4e0001-6a92-4bc7-a915-d0ac24b8f701';
const vitalinkReading = '7b4e0002-6a92-4bc7-a915-d0ac24b8f701';

class SensorReading {
  const SensorReading(this.test, this.force1, this.force2, this.flex);
  final bool test;
  final int force1, force2, flex;
  /// Un paquete completo por notificación; como máximo 19 bytes ASCII.
  static SensorReading? parse(List<int> bytes) {
    try {
      final p = ascii.decode(bytes).trim().split(',');
      if (p.length != 5 || p[0] != 'V1' || !['T', 'R'].contains(p[1])) return null;
      final v = p.skip(2).map(int.tryParse).toList();
      if (v.any((n) => n == null || n < 0 || n > 4095)) return null;
      return SensorReading(p[1] == 'T', v[0]!, v[1]!, v[2]!);
    } catch (_) { return null; }
  }
}

class BleLink extends ChangeNotifier {
  bool scanning = false, connecting = false, connected = false;
  String? error, deviceName;
  List<ScanResult> devices = [];
  SensorReading? reading;
  DateTime? receivedAt;
  SensorReading? restingReading;
  BluetoothDevice? _device;
  StreamSubscription<List<ScanResult>>? _scan;
  StreamSubscription<bool>? _scanState;
  StreamSubscription<BluetoothConnectionState>? _connection;
  StreamSubscription<List<int>>? _values;
  Timer? _watchdog;
  int _epoch = 0;
  bool _disposed = false;
  bool get supportedPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get fresh => connected && reading != null && receivedAt != null &&
    DateTime.now().difference(receivedAt!) < const Duration(seconds: 3);
  void _changed() { if (!_disposed) notifyListeners(); }
  String get status => connecting ? 'Conectando con el muñeco…' : !connected ?
    'Conectemos tu muñeco' : reading == null ? 'Tu muñeco está conectado' : !fresh ?
    'Esperamos la respuesta de tu muñeco' : reading!.test ? 'Conectado · modo de prueba' : 'Tu muñeco está respondiendo';
  Future<void> scan() async {
    if (connecting || connected || scanning) return;
    if (!supportedPlatform) { error = 'Para conectar tu muñeco, abre VITALINK en tu teléfono Android.'; _changed(); return; }
    error = null; devices = []; scanning = true; _changed();
    try {
      if (!await FlutterBluePlus.isSupported) throw StateError('Bluetooth no disponible');
      await _scan?.cancel(); await _scanState?.cancel();
      _scan = FlutterBluePlus.onScanResults.listen((results) {
        devices = results.toList()..sort((a, b) => b.rssi.compareTo(a.rssi)); _changed();
      }, onError: (Object _) { error = 'No pudimos buscar tu muñeco. Revisa que Bluetooth esté encendido y permite Dispositivos cercanos.'; _changed(); });
      _scanState = FlutterBluePlus.isScanning.listen((value) { scanning = value; _changed(); });
      await FlutterBluePlus.startScan(withServices: [Guid(vitalinkService)], timeout: const Duration(seconds: 10));
    } catch (_) {
      scanning = false;
      error = 'No pudimos buscar tu muñeco. Activa Bluetooth y permite Dispositivos cercanos en los ajustes de VITALINK.';
      _changed();
    }
  }
  Future<void> stopScan() async {
    if (supportedPlatform && scanning) { try { await FlutterBluePlus.stopScan(); } catch (_) {} }
    await _scan?.cancel(); _scan = null;
    await _scanState?.cancel(); _scanState = null;
    scanning = false; _changed();
  }
  Future<void> connect(ScanResult result) async {
    if (connecting || connected) return;
    connecting = true; error = null; reading = null; receivedAt = null; restingReading = null; _changed();
    final epoch = ++_epoch;
    final device = result.device;
    try {
      await stopScan();
      await _values?.cancel(); _values = null;
      await _connection?.cancel(); _connection = null;
      _watchdog?.cancel(); _watchdog = null;
      if (_device != null) { try { await _device!.disconnect(); } catch (_) {} }
      _device = device;
      deviceName = result.advertisementData.advName.isNotEmpty ? result.advertisementData.advName : 'VITALINK';
      await device.connect(timeout: const Duration(seconds: 15), mtu: null);
      if (epoch != _epoch) return;
      connected = true;
      _connection = device.connectionState.listen((value) {
        if (epoch != _epoch) return;
        if (value == BluetoothConnectionState.disconnected) {
          connected = false; connecting = false; reading = null; receivedAt = null; restingReading = null;
          error = 'Nos desconectamos de tu muñeco. Acércalo y vuelve a conectar.';
          _watchdog?.cancel(); _changed();
        }
      });
      final services = await device.discoverServices();
      if (epoch != _epoch || !connected) throw StateError('Desconectado');
      BluetoothCharacteristic? characteristic;
      for (final service in services) {
        if (service.uuid == Guid(vitalinkService)) {
          for (final c in service.characteristics) {
            if (c.uuid == Guid(vitalinkReading) && c.properties.notify) characteristic = c;
          }
        }
      }
      if (characteristic == null) throw StateError('Programa incompatible');
      _values = characteristic.onValueReceived.listen((bytes) {
        if (epoch != _epoch || !connected) return;
        final sample = SensorReading.parse(bytes);
        if (sample == null) { error = 'No pudimos entender la respuesta de tu muñeco. Vuelve a conectar; si continúa, pide ayuda a tu equipo.'; _changed(); return; }
        if (reading?.test != sample.test) restingReading = null;
        reading = sample; receivedAt = DateTime.now(); error = null; _changed();
      });
      await characteristic.setNotifyValue(true);
      if (epoch != _epoch) return;
      connecting = false;
      _watchdog = Timer.periodic(const Duration(seconds: 1), (_) => _changed());
      _changed();
    } catch (_) {
      if (epoch != _epoch) return;
      await disconnect(); error = 'No pudimos conectar tu muñeco. Comprueba que esté encendido y cerca, y vuelve a buscar. Si continúa, pide ayuda a tu equipo.'; _changed();
    }
  }
  void saveRestingReading() { if (fresh) { restingReading = reading; _changed(); } }
  Future<void> disconnect() async {
    ++_epoch; _watchdog?.cancel(); _watchdog = null;
    await _values?.cancel(); _values = null;
    await _connection?.cancel(); _connection = null;
    final old = _device; _device = null;
    connected = false; connecting = false; reading = null; receivedAt = null; restingReading = null; deviceName = null; error = null;
    if (old != null) { try { await old.disconnect(); } catch (_) {} }
    _changed();
  }
  @override
  void dispose() {
    _disposed = true; ++_epoch;
    _watchdog?.cancel(); _scan?.cancel(); _scanState?.cancel(); _values?.cancel(); _connection?.cancel();
    if (_device != null) unawaited(_device!.disconnect().catchError((_) {}));
    super.dispose();
  }
}
