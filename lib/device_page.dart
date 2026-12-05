import 'package:flutter/material.dart';
import 'ble_link.dart';
import 'visual.dart';

class LiveDevicePanel extends StatelessWidget {
  const LiveDevicePanel({super.key, required this.link, this.compact = false});
  final BleLink link;
  final bool compact;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: link, builder: (context, _) => Card(
    child: Padding(padding: EdgeInsets.all(compact ? 16 : 20), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Icon(link.connected ? Icons.bluetooth_connected : Icons.bluetooth, color: sea),
          const SizedBox(width: 10), Expanded(child: Text(link.status, style: const TextStyle(fontWeight: FontWeight.w700)))]),
        const SizedBox(height: 8),
        Text(link.connected ? (link.fresh ? link.reading!.test ? 'Estás probando la conexión. Los cambios son de ejemplo.' :
          'Ya podemos ver los cambios mientras practicas con tu muñeco.' : 'Esperamos una nueva respuesta de tu muñeco.') :
          'Conecta tu muñeco para acompañar la práctica, o explora con los botones.', style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => DevicePage(link: link))), icon: const Icon(Icons.settings_bluetooth),
          label: Text(link.connected ? 'Ver mi muñeco' : 'Conectar mi muñeco')),
      ]))));
}

class DevicePage extends StatefulWidget {
  const DevicePage({super.key, required this.link});
  final BleLink link;
  @override
  State<DevicePage> createState() => _DevicePageState();
}
class _DevicePageState extends State<DevicePage> {
  @override
  void dispose() { widget.link.stopScan(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Tu compañero de práctica')),
    body: AnimatedBuilder(animation: widget.link, builder: (context, _) {
      final link = widget.link;
      return Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Text(link.status, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 12),
          const Text('Vamos a conectar tu muñeco', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const Text('1. Enciende tu muñeco y colócalo cerca.\n2. Activa Bluetooth en tu teléfono.\n3. Toca Buscar mi muñeco y elígelo en la lista.'),
          const SizedBox(height: 16),
          if (link.error != null) Semantics(liveRegion: true, child: Padding(padding: const EdgeInsets.only(bottom: 16),
            child: Text(link.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)))),
          if (link.connecting) const LinearProgressIndicator(),
          if (!link.connected) ...[
            FilledButton.icon(onPressed: link.connecting ? null : link.scanning ? link.stopScan : link.scan,
              icon: Icon(link.scanning ? Icons.stop : Icons.search), label: Text(link.scanning ? 'Detener búsqueda' : 'Buscar mi muñeco')),
            const SizedBox(height: 16),
            if (link.scanning) const Text('Estamos buscando tu muñeco…'),
            if (!link.scanning && link.devices.isEmpty) const Text('Si no aparece, comprueba que esté encendido y cerca. Si lo está usando otro teléfono, desconéctalo de ahí y vuelve a buscar.'),
            for (final result in link.devices) Card(child: ListTile(
              leading: const Icon(Icons.bluetooth, color: sea),
              title: Text(result.advertisementData.advName.contains('PRUEBA') ? 'Muñeco de prueba' : 'Muñeco VITALINK'),
              subtitle: const Text('Toca para conectar'),
              trailing: const Icon(Icons.chevron_right), onTap: link.connecting ? null : () => link.connect(result))),
          ] else ...[
            Text(link.reading?.test == true ? 'Prueba de conexión' : 'Tu muñeco VITALINK'), const SizedBox(height: 12),
            if (link.fresh) SensorReadings(link: link) else const Text('Tu muñeco está conectado. Esperamos su respuesta…'),
            const SizedBox(height: 20),
            FilledButton(onPressed: link.connecting ? null : () => Navigator.of(context).pop(), child: const Text('Continuar')),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: link.connecting ? null : link.disconnect, child: const Text('Desconectar mi muñeco')),
          ],
          const SizedBox(height: 20),
          const Text('Practica a tu ritmo y solo con el muñeco. En esta versión, las barras muestran cambios; no indican si el vendaje está bien colocado.',
            style: TextStyle(fontSize: 13, height: 1.5)),
        ])));
    }));
}

class SensorReadings extends StatelessWidget {
  const SensorReadings({super.key, required this.link})
    : embedded = false, rcpRest = null;
  const SensorReadings.rcp({super.key, required this.link, required this.rcpRest})
    : embedded = true;
  final BleLink link;
  final bool embedded;
  final SensorReading? rcpRest;

  @override
  Widget build(BuildContext context) {
    if (!link.fresh) return const SizedBox.shrink();
    final r = link.reading!;
    final rest = embedded ? rcpRest : link.restingReading;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.sensors, color: sea),
          const SizedBox(width: 8),
          Expanded(child: Text(r.test ? 'Lecturas de prueba' : embedded ? 'Sensores en vivo' : 'Tu muñeco responde',
            style: Theme.of(context).textTheme.titleMedium)),
        ]),
        const SizedBox(height: 8),
        if (!embedded) Text(r.test ? 'Estos datos son de ejemplo para probar la conexión.' :
          'Ve cómo cambian la presión y el movimiento mientras practicas.'),
        const SizedBox(height: 10),
        Text(rest == null
          ? (embedded ? 'Ajusta el sensor en reposo para activar los colores.' :
            'Deja el muñeco quieto y sin presionarlo. Guarda el reposo para activar los colores.')
          : 'Los colores indican cuánto cambió cada lectura desde el reposo.'),
        for (final item in [
          (embedded ? 'Presión del pecho · zona 1' : 'Presión · zona 1', Icons.touch_app_outlined, r.force1, rest?.force1),
          ('Presión · zona 2', Icons.touch_app_outlined, r.force2, rest?.force2),
          (embedded ? 'Flexión' : 'Movimiento del tobillo', Icons.swap_vert, r.flex, rest?.flex),
        ]) ...[
          const SizedBox(height: 12),
          _SensorMeter(title: item.$1, icon: item.$2,
            value: item.$4 == null ? item.$3 : (item.$3 - item.$4!).abs(),
            hasReference: rest != null),
        ],
        if (!embedded) ...[
        const SizedBox(height: 16),
        OutlinedButton.icon(onPressed: link.saveRestingReading,
          icon: const Icon(Icons.adjust),
          label: Text(rest == null ? 'Guardar reposo' : 'Volver a guardar reposo')),
        const SizedBox(height: 8),
        Text('Los niveles son orientativos. No indican si el vendaje quedó bien ni califican la técnica.',
          style: Theme.of(context).textTheme.bodySmall),
        ],
      ]);
    return embedded ? content : Card(child: Padding(padding: const EdgeInsets.all(18), child: content));
  }
}

class _SensorMeter extends StatelessWidget {
  const _SensorMeter({required this.title, required this.icon,
    required this.value, required this.hasReference});
  final String title;
  final IconData icon;
  final int value;
  final bool hasReference;

  @override
  Widget build(BuildContext context) {
    final fraction = (value / 4095).clamp(0.0, 1.0).toDouble();
    final (label, color, background, symbol) = switch (fraction) {
      _ when !hasReference => ('Sin referencia', const Color(0xFF4F6570), const Color(0xFFEAF0F3), Icons.remove),
      < 0.08 => ('Estable', const Color(0xFF176746), const Color(0xFFE6F4EA), Icons.check_circle_outline),
      < 0.18 => ('Moderado', const Color(0xFF765500), const Color(0xFFFFF3C4), Icons.info_outline),
      < 0.35 => ('Alto', const Color(0xFFA34A06), const Color(0xFFFFE7D4), Icons.warning_amber_rounded),
      _ => ('Muy alto', const Color(0xFFA72632), const Color(0xFFFCE8EA), Icons.error_outline),
    };
    final barColor = hasReference && fraction >= 0.08 && fraction < 0.18
      ? const Color(0xFFD3A000) : color;
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16)),
      child: Padding(padding: const EdgeInsets.all(13), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: fraction, minHeight: 12,
            borderRadius: BorderRadius.circular(8),
            color: barColor, backgroundColor: color.withAlpha(36),
            semanticsLabel: title, semanticsValue: label),
          const SizedBox(height: 8),
          Row(children: [
            Icon(symbol, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700))),
          ]),
        ])),
    );
  }
}
