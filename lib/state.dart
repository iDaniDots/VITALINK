import 'dart:convert';
import 'accounts.dart';
import 'ble_link.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const learningGoals = ['Conocer lo básico', 'Reforzar mis conocimientos', 'Practicar para mi clase'];

class Attempt {
  const Attempt(this.lesson, this.correct, this.total, this.seconds, this.date, {this.review, this.eventCount, this.missedQuestions, this.reviewOnly = false, this.practiceSteps, this.physicalPractice = false});
  final String lesson;
  final int correct, total, seconds;
  final DateTime date;
  final List<String>? review;
  final int? eventCount, practiceSteps;
  final List<int>? missedQuestions;
  final bool reviewOnly, physicalPractice;
  int get percentage => total == 0 ? 0 : (correct * 100 / total).round();
  Map<String, dynamic> toJson() => {'lesson': lesson, 'correct': correct,
    'total': total, 'seconds': seconds, 'date': date.toIso8601String(),
    if (review != null) 'review': review, if (eventCount != null) 'eventCount': eventCount,
    if (missedQuestions != null) 'missedQuestions': missedQuestions, 'reviewOnly': reviewOnly, 'physicalPractice': physicalPractice,
    if (practiceSteps != null) 'practiceSteps': practiceSteps};
  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(j['lesson'] as String,
    j['correct'] as int, j['total'] as int, j['seconds'] as int,
    DateTime.parse(j['date'] as String),
    review: j['review'] is List ? (j['review'] as List).whereType<String>().toList() : null,
    eventCount: j['eventCount'] is int ? j['eventCount'] as int : null,
    missedQuestions: j['missedQuestions'] is List ? (j['missedQuestions'] as List).whereType<int>().toList() : null,
    reviewOnly: j['reviewOnly'] == true, physicalPractice: j['physicalPractice'] == true,
    practiceSteps: j['practiceSteps'] is int ? j['practiceSteps'] as int : null);
}

class AppState extends ChangeNotifier {
  AppState(this.prefs, {AccountService? accounts}) : accounts = accounts ?? AccountService();
  final AccountService accounts;
  final BleLink ble = BleLink();
  AccountIdentity? account;
  bool get signedIn => account != null;
  String profileKey(String key) => account == null ? key : 'account_${account!.uid}_$key';

  Future<void> restoreSession() async {
    final identity = accounts.current;
    if (identity != null) await enterAccount(identity);
  }
  Future<void> enterAccount(AccountIdentity identity) async {
    account = identity;
    await load();
    if (name.isEmpty) {
      name = identity.displayName.isNotEmpty ? identity.displayName : identity.email.split('@').first;
    }
    await save();
  }
  Future<void> enterGuest() async {
    // Un cierre de sesión nunca copia datos de una cuenta al invitado.
    if (account != null || accounts.current != null) await accounts.logout();
    account = null;
    await load();
    if (name.isEmpty) name = 'Participante';
    await save();
  }
  Future<void> logout() async {
    await accounts.logout();
    account = null;
    await load();
    notifyListeners();
  }
  Future<void> refreshAccount() async {
    final updated = await accounts.refresh();
    if (updated == null) { await logout(); return; }
    account = updated;
    notifyListeners();
  }
  final SharedPreferences prefs;
  String name = '';
  bool onboardingComplete = false, useGooglePhoto = false;
  int guideCompanion = 0, profileBackground = 0;
  int avatar = 0;
  int profileColor = 0;
  String bio = '';
  String learningGoal = learningGoals[0];
  String preferredLesson = 'rcp';
  List<Attempt> attempts = [];
  Set<String> studied = {};
  final Map<String, int> lessonPositions = {};
  final Map<String, int> lessonSteps = {};
  String? lastLesson;
  Future<void> rememberLesson(String id, {required int position, required int reviewed}) async {
    lastLesson = id; lessonPositions[id] = position;
    if (reviewed > (lessonSteps[id] ?? 0)) lessonSteps[id] = reviewed;
    await save();
  }
  String? storageError;
  double textScale = 1;
  bool highContrast = false;
  double speechRate = 1;
  Map<String, String>? ttsVoice;
  final Map<String, String> videoUrls = {};
  Future<void> updateAccessibility({double? scale, bool? contrast, double? rate}) async {
    if (scale != null) textScale = scale.clamp(1.0, 1.6).toDouble();
    if (contrast != null) highContrast = contrast;
    if (rate != null) speechRate = rate.clamp(0.85, 1.15).toDouble();
    await save();
  }
  Future<void> selectVoice(Map<String, String>? voice) async {
    ttsVoice = voice;
    await save();
  }
  Future<void> setVideo(String id, String url) async {
    if (url.trim().isEmpty) { videoUrls.remove(id); }
    else { videoUrls[id] = url.trim(); }
    await save();
  }
  Future<void> load() async {
    storageError = null;
    ttsVoice = null;
    videoUrls.clear();
    name = prefs.getString(profileKey('name')) ?? '';
    onboardingComplete = prefs.getBool(profileKey('onboardingComplete')) ?? name.isNotEmpty;
    useGooglePhoto = prefs.getBool(profileKey('useGooglePhoto')) ?? false;
    guideCompanion = (prefs.getInt(profileKey('guideCompanion')) ?? 0).clamp(0, 1).toInt();
    profileBackground = (prefs.getInt(profileKey('profileBackground')) ?? 0).clamp(0, 2).toInt();
    textScale = (prefs.getDouble('textScale') ?? 1).clamp(1.0, 1.6).toDouble();
    highContrast = prefs.getBool('highContrast') ?? false;
    speechRate = prefs.getInt('audioVersion') == 2
      ? (prefs.getDouble('speechRate') ?? 1).clamp(0.85, 1.15).toDouble() : 1;
    try {
      final value = jsonDecode(prefs.getString('ttsVoice') ?? 'null');
      if (value is Map && value['name'] is String && value['locale'] is String) {
        ttsVoice = {'name': value['name'] as String, 'locale': value['locale'] as String};
      }
    } catch (_) { ttsVoice = null; }
    for (final id in ['rcp', 'torcedura']) {
      final url = prefs.getString('video_$id');
      if (url != null && url.isNotEmpty) videoUrls[id] = url;
    }
    avatar = (prefs.getInt(profileKey('avatar')) ?? 0).clamp(0, 7).toInt();
    profileColor = (prefs.getInt(profileKey('profileColor')) ?? 0).clamp(0, 5).toInt();
    bio = prefs.getString(profileKey('bio')) ?? '';
    final savedGoal = prefs.getString(profileKey('learningGoal'));
    learningGoal = learningGoals.contains(savedGoal) ? savedGoal! : learningGoals[0];
    preferredLesson = prefs.getString(profileKey('preferredLesson')) == 'torcedura' ? 'torcedura' : 'rcp';
    studied = (prefs.getStringList(profileKey('studied')) ?? []).toSet();
    lastLesson = prefs.getString(profileKey('lastLesson'));
    lessonPositions.clear(); lessonSteps.clear();
    for (final id in ['rcp', 'torcedura']) {
      lessonPositions[id] = (prefs.getInt(profileKey('position_$id')) ?? 0).clamp(0, id == 'rcp' ? 3 : 4).toInt();
      lessonSteps[id] = (prefs.getInt(profileKey('steps_$id')) ?? 0).clamp(0, id == 'rcp' ? 4 : 5).toInt();
    }
    try {
      attempts = (jsonDecode(prefs.getString(profileKey('attempts')) ?? '[]') as List)
        .map((e) => Attempt.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      attempts = [];
      storageError = 'No se pudo leer el historial anterior.';
    }
  }
  Future<void> save() async {
    try {
      final ok = await Future.wait([
        prefs.setBool(profileKey('onboardingComplete'), onboardingComplete),
        prefs.setBool(profileKey('useGooglePhoto'), useGooglePhoto),
        prefs.setInt(profileKey('guideCompanion'), guideCompanion),
        prefs.setInt(profileKey('profileBackground'), profileBackground),
        prefs.setString(profileKey('name'), name), prefs.setInt(profileKey('avatar'), avatar),
        prefs.setInt(profileKey('profileColor'), profileColor), prefs.setString(profileKey('bio'), bio),
        prefs.setString(profileKey('learningGoal'), learningGoal), prefs.setString(profileKey('preferredLesson'), preferredLesson),
        prefs.setDouble('textScale', textScale), prefs.setBool('highContrast', highContrast),
        prefs.setDouble('speechRate', speechRate),
        prefs.setInt('audioVersion', 2), prefs.setString('ttsVoice', jsonEncode(ttsVoice)),
        prefs.setString('video_rcp', videoUrls['rcp'] ?? ''),
        prefs.setString('video_torcedura', videoUrls['torcedura'] ?? ''),
        prefs.setStringList(profileKey('studied'), studied.toList()),
        prefs.setString(profileKey('lastLesson'), lastLesson ?? ''),
        for (final id in ['rcp', 'torcedura']) ...[
          prefs.setInt(profileKey('position_$id'), lessonPositions[id] ?? 0),
          prefs.setInt(profileKey('steps_$id'), lessonSteps[id] ?? 0)],
        prefs.setString(profileKey('attempts'), jsonEncode(attempts.map((e) => e.toJson()).toList())),
      ]);
      storageError = ok.every((v) => v) ? null : 'No se pudieron guardar todos los datos.';
    } catch (_) { storageError = 'No se pudieron guardar los cambios en este dispositivo.'; }
    notifyListeners();
  }
  @override
  void dispose() { ble.dispose(); super.dispose(); }
  Future<void> clear() async {
    for (final key in ['onboardingComplete', 'useGooglePhoto', 'guideCompanion', 'profileBackground', 'name', 'avatar', 'profileColor', 'bio', 'learningGoal', 'preferredLesson', 'studied', 'attempts', 'lastLesson',
      'position_rcp', 'position_torcedura', 'steps_rcp', 'steps_torcedura']) { await prefs.remove(profileKey(key)); }
    onboardingComplete = false; useGooglePhoto = false; guideCompanion = 0; profileBackground = 0;
    name = ''; avatar = 0; profileColor = 0; bio = '';
    learningGoal = learningGoals[0]; preferredLesson = 'rcp';
    studied = {}; attempts = []; storageError = null;
    lessonPositions.clear(); lessonSteps.clear(); lastLesson = null;
    notifyListeners();
  }
}
