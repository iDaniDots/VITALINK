import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:auxilio_pmv/ble_link.dart';

void main() {
  test('Distingue datos de prueba y lecturas reales', () {
    final demo = SensorReading.parse(ascii.encode('V1,T,0,1800,2500'))!;
    expect(demo.test, isTrue); expect(demo.force1, 0); expect(demo.force2, 1800); expect(demo.flex, 2500);
    final real = SensorReading.parse(ascii.encode('V1,R,4095,0,2048'))!;
    expect(real.test, isFalse); expect(real.force1, 4095);
  });
  test('Rechaza datos incompletos, fuera de rango o incompatibles', () {
    for (final frame in ['V1,T,1,2', 'V1,T,1,2,3,4', 'V2,R,1,2,3',
      'V1,X,1,2,3', 'V1,R,-1,0,0', 'V1,R,4096,0,0', 'V1,T,a,0,1']) {
      expect(SensorReading.parse(ascii.encode(frame)), isNull, reason: frame);
    }
    expect(SensorReading.parse([255, 128]), isNull);
  });
  test('El paquete maximo cabe en una notificacion BLE con MTU 23', () {
    expect(ascii.encode('V1,R,4095,4095,4095').length, lessThanOrEqualTo(20));
  });
  test('Una placa sin conectar no presenta lecturas vigentes', () {
    final link = BleLink();
    link.reading = const SensorReading(false, 100, 200, 300);
    link.receivedAt = DateTime.now();
    expect(link.fresh, isFalse);
    link.connected = true; expect(link.fresh, isTrue);
    link.receivedAt = DateTime.now().subtract(const Duration(seconds: 4));
    expect(link.fresh, isFalse); expect(link.status, 'Esperamos la respuesta de tu muñeco');
    link.dispose();
  });
  test('Referencia de flexion requiere datos recientes y se borra al desconectar', () async {
    final link = BleLink(); link.connected = true;
    link.reading = const SensorReading(true, 0, 0, 2100); link.receivedAt = DateTime.now();
    link.setFlexBaseline(); expect(link.flexBaseline, 2100);
    await link.disconnect(); expect(link.flexBaseline, isNull); expect(link.reading, isNull);
    expect(link.connected, isFalse); link.dispose();
  });
}
