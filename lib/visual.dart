import 'package:flutter/material.dart';

const sea = Color(0xFF167D8D);
const navy = Color(0xFF102F46);
const mint = Color(0xFFE5F4EF);
const canvas = Color(0xFFF4F7F6);

ThemeData vitalinkTheme(bool contrast) {
  final scheme = ColorScheme.fromSeed(seedColor: sea).copyWith(
    primary: contrast ? navy : sea, onPrimary: Colors.white,
    secondary: const Color(0xFF407D69), surface: Colors.white,
    onSurface: navy, outline: const Color(0xFF71868B));
  return ThemeData(useMaterial3: true, colorScheme: scheme,
    scaffoldBackgroundColor: canvas, visualDensity: VisualDensity.standard,
    appBarTheme: const AppBarTheme(backgroundColor: canvas, foregroundColor: navy,
      surfaceTintColor: Colors.transparent, centerTitle: false, elevation: 0,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: navy)),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: navy, height: 1.15),
      titleLarge: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: navy),
      bodyLarge: TextStyle(fontSize: 16, height: 1.55, color: navy),
      bodyMedium: TextStyle(fontSize: 15, height: 1.5, color: navy),
      bodySmall: TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF48616C))),
    cardTheme: CardThemeData(color: Colors.white, surfaceTintColor: Colors.transparent,
      elevation: 0, margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: contrast ? navy : const Color(0xFFDFE8E5), width: contrast ? 2 : 1))),
    dividerTheme: const DividerThemeData(color: Color(0xFFE0E9E6)),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: sea,
      linearTrackColor: Color(0xFFDCEBE7)),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: Colors.white,
      indicatorColor: contrast ? const Color(0xFFC1E5DD) : const Color(0xFFDDF1E9),
      elevation: 0, labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
        fontSize: 12, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500, color: navy))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFBACDC7))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFBACDC7)))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(48, 54), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 54), foregroundColor: navy,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      side: BorderSide(color: contrast ? navy : const Color(0xFF8DA9A4), width: contrast ? 2 : 1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      iconColor: sea, textColor: navy),
  );
}

class AppBrand extends StatelessWidget {
  const AppBrand({super.key, this.large = false});
  final bool large;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/branding/vitalink.png',
      width: large ? 58 : 36, height: large ? 58 : 36, fit: BoxFit.contain,
      excludeFromSemantics: true, errorBuilder: (_, __, ___) => Icon(Icons.health_and_safety_outlined, size: large ? 58 : 36, color: sea))),
    const SizedBox(width: 10),
    Flexible(child: Text('VITALINK', maxLines: 1, overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: large ? 26 : 19, fontWeight: FontWeight.w800,
      letterSpacing: 1.5, color: navy))),
  ]);
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.icon = Icons.auto_awesome_outlined,
    this.color = sea, this.background = mint});
  final String text;
  final IconData icon;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: color),
      const SizedBox(width: 7), Flexible(child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)))]));
}

/// Solo abrevia el saludo; el nombre guardado y el perfil permanecen completos.
String greetingName(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  return words.isEmpty ? 'Participante' : words.take(2).join(' ');
}

class LearningHero extends StatelessWidget {
  const LearningHero({super.key, required this.name, this.welcome = false, this.compact = false});
  final String name;
  final bool welcome, compact;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    if (compact) {
      return Container(padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD3E6DE))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('APRENDE A CUIDAR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sea)),
              const SizedBox(height: 8), Text('Hola, $name',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15, color: navy)),
            ])),
            const SizedBox(width: 12),
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset(
              'assets/illustrations/rcp_0.png', width: 76, height: 76, fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const SizedBox(width: 76, height: 76,
                child: Icon(Icons.school_outlined, size: 40, color: sea)))),
          ]),
          const SizedBox(height: 12),
          const Text('Un paso a la vez. Hoy puedes seguir aprendiendo.', style: TextStyle(color: navy, height: 1.4)),
        ]));
    }
    final wide = box.maxWidth >= 650 && MediaQuery.textScalerOf(context).scale(1) < 1.4;
    final copy = Padding(padding: EdgeInsets.all(wide ? 32 : 24), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        const Tag('APRENDE A CUIDAR', icon: Icons.favorite_outline),
        const SizedBox(height: 18),
        Text(welcome ? 'Pequeños pasos.\nUna gran ayuda.' : 'Hola, $name',
          style: TextStyle(fontSize: wide ? 34 : 28, fontWeight: FontWeight.w800, height: 1.16, color: navy)),
        const SizedBox(height: 14),
        Text(welcome ? 'Aprende, practica y gana confianza con escenarios de RCP y torceduras.' :
          'Hoy puedes aprender algo que ayude a otros. Avanza a tu ritmo, un paso a la vez.',
          style: const TextStyle(fontSize: 16, height: 1.6, color: Color(0xFF365C61))),
        const SizedBox(height: 18),
        const Wrap(spacing: 8, runSpacing: 8, children: [
          Tag('Pasos guiados', icon: Icons.route_outlined, background: Colors.white),
          Tag('Audio de apoyo', icon: Icons.headphones_outlined, background: Colors.white)]),
      ]));
    final art = Image.asset('assets/illustrations/rcp_0.png', fit: BoxFit.cover,
      semanticLabel: 'Personajes animales aprenden con un muñeco de trapo',
      errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.school_outlined, size: 72, color: sea)));
    return Container(clipBehavior: Clip.antiAlias, decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28), color: const Color(0xFFE4F2ED),
      border: Border.all(color: const Color(0xFFD3E6DE))),
      child: wide ? IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(flex: 5, child: copy), Expanded(flex: 4, child: art)])) :
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 185, child: art), copy]));
  });
}

class ModuleCard extends StatelessWidget {
  const ModuleCard({super.key, required this.title, required this.subtitle, required this.image,
    required this.steps, required this.studied, required this.learn, required this.practice,
    required this.rcp});
  final String title, subtitle, image;
  final int steps;
  final bool studied, rcp;
  final VoidCallback learn, practice;
  @override
  Widget build(BuildContext context) {
    final accent = rcp ? sea : const Color(0xFF72573A);
    return Card(clipBehavior: Clip.antiAlias, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Stack(children: [AspectRatio(aspectRatio: 2, child: Image.asset(image, fit: BoxFit.cover,
        excludeFromSemantics: true, errorBuilder: (_, __, ___) => ColoredBox(color: mint,
          child: Icon(rcp ? Icons.monitor_heart_outlined : Icons.accessibility_new, size: 60, color: accent)))),
        Positioned(top: 14, left: 14, child: Tag(rcp ? '01 · RCP' : '02 · TOBILLO',
          icon: rcp ? Icons.favorite_outline : Icons.directions_walk, color: accent, background: Colors.white))]),
      Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: navy)),
        const SizedBox(height: 8), Text(subtitle), const SizedBox(height: 16),
        Wrap(spacing: 14, runSpacing: 8, children: [Text('$steps pasos', style: TextStyle(color: accent, fontWeight: FontWeight.w600)),
          if (studied) const Text('✓ Contenido revisado', style: TextStyle(color: Color(0xFF237A51)))
          else const Text('A tu ritmo', style: TextStyle(color: Color(0xFF48616C)))]),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, box) {
          final buttons = [FilledButton(onPressed: learn, child: const Text('Aprender')),
            OutlinedButton(onPressed: practice, child: const Text('Practicar'))];
          if (box.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(1) > 1.3) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [buttons[0], const SizedBox(height: 10), buttons[1]]);
          }
          return Row(children: [Expanded(child: buttons[0]), const SizedBox(width: 10), Expanded(child: buttons[1])]);
        }),
      ])),
    ]));
  }
}

class ProgressSummary extends StatelessWidget {
  const ProgressSummary({super.key, required this.studied, required this.attempts, required this.open});
  final int studied, attempts;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.insights_outlined, color: sea), const SizedBox(width: 10),
        const Expanded(child: Text('Tu avance', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)))]),
      const SizedBox(height: 16),
      Text('$studied de 2 módulos revisados · $attempts evaluaciones'),
      const SizedBox(height: 14), LinearProgressIndicator(value: studied / 2, semanticsLabel: 'Módulos revisados'),
      const SizedBox(height: 8), TextButton(onPressed: open, child: const Text('Ver mi progreso →')),
    ])));
}

const profileAnimals = ['🦌', '🦉', '🐻', '🐰', '🦊', '🐱', '🐶', ''];
const profileAnimalNames = ['Venadito', 'Búho', 'Osito', 'Conejito', 'Zorrito', 'Gatito', 'Perrito', 'Inicial'];
const profileColors = [sea, Color(0xFF5266A6), Color(0xFF9B506C),
  Color(0xFF477B58), Color(0xFF9A6B32), Color(0xFF6F59A2)];
const profileColorNames = ['Verde agua', 'Azul', 'Rosa', 'Bosque', 'Miel', 'Lavanda'];

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.avatar, required this.color, required this.name, this.radius = 32});
  final int avatar, color;
  final String name;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final index = avatar.clamp(0, profileAnimals.length - 1).toInt();
    final tint = profileColors[color.clamp(0, profileColors.length - 1).toInt()];
    return Semantics(label: 'Avatar ${profileAnimalNames[index]}', child: Container(
      width: radius * 2, height: radius * 2, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Color.lerp(tint, Colors.white, .87),
        border: Border.all(color: tint, width: 2)),
      child: ExcludeSemantics(child: Text(index == 7 ? (name.trim().isEmpty ? 'V' : name.trim().characters.first.toUpperCase()) : profileAnimals[index],
        textScaler: TextScaler.noScaling, style: TextStyle(fontSize: radius, color: navy, fontWeight: FontWeight.w800)))));
  }
}

class ProfileStat extends StatelessWidget {
  const ProfileStat(this.value, this.label, this.icon, {super.key});
  final String value, label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFDFE8E5))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: sea), const SizedBox(height: 10),
      Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: navy)),
      Text(label),
    ]));
}
