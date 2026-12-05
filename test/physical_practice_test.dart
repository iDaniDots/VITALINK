import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auxilio_pmv/ble_link.dart';
import 'package:auxilio_pmv/content.dart';
import 'package:auxilio_pmv/main.dart';
import 'package:auxilio_pmv/state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Historial distingue practica con muneco y conserva intentos anteriores', () {
    final a = Attempt('torcedura', 3, 4, 70, DateTime(2026), physicalPractice: true);
    expect(Attempt.fromJson(a.toJson()).physicalPractice, isTrue);
    final old = a.toJson()..remove('physicalPractice');
    expect(Attempt.fromJson(old).physicalPractice, isFalse);
  });
  testWidgets('Practica con muneco exige respuestas reales y recientes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState(await SharedPreferences.getInstance());
    final lesson = lessons.firstWhere((l) => l.id == 'torcedura');
    final target = find.byKey(const ValueKey('start-doll-practice'));
    Future<void> render(int key) async {
      await tester.pumpWidget(MaterialApp(home: Preparation(key: ValueKey(key), state: s, lesson: lesson)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 120, scrollable: find.descendant(
        of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
      await tester.ensureVisible(target); await tester.pumpAndSettle();
    }
    await render(1); expect(tester.widget<FilledButton>(target).onPressed, isNull);
    s.ble.connected = true; s.ble.reading = const SensorReading(true, 10, 20, 2000);
    s.ble.receivedAt = DateTime.now();
    await render(2); expect(tester.widget<FilledButton>(target).onPressed, isNull);
    s.ble.reading = const SensorReading(false, 10, 20, 2000); s.ble.receivedAt = DateTime.now();
    await render(3); expect(tester.widget<FilledButton>(target).onPressed, isNotNull);
    s.ble.receivedAt = DateTime.now().subtract(const Duration(seconds: 5));
    await render(4); expect(tester.widget<FilledButton>(target).onPressed, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink()); s.dispose();
  });
}
