import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gunwave/data/database/app_database.dart';
import 'package:gunwave/data/models/combat_feedback_preferences.dart';

final combatFeedbackPreferencesProvider = Provider(
  (ref) => CombatFeedbackPreferencesRepository(ref.read(appDatabaseProvider)),
);

class CombatFeedbackPreferencesRepository {
  CombatFeedbackPreferencesRepository(this.database);
  static const storageKey = 'combat_feedback';
  final AppDatabase database;
  Future<void> _pending = Future.value();
  Future<CombatFeedbackPreferences> load() async {
    final row = await (database.select(
      database.settings,
    )..where((s) => s.key.equals(storageKey))).getSingleOrNull();
    if (row == null) return const CombatFeedbackPreferences();
    try {
      final json = jsonDecode(row.value) as Map<String, dynamic>;
      return CombatFeedbackPreferences(
        shake: json['shake'] is int ? (json['shake'] as int).clamp(0, 2) : 1,
        hitPause: json['hitPause'] is bool ? json['hitPause'] as bool : true,
        haptics: json['haptics'] == true,
        sfx: json['sfx'] is bool ? json['sfx'] as bool : true,
      );
    } on FormatException {
      return const CombatFeedbackPreferences();
    } on TypeError {
      return const CombatFeedbackPreferences();
    }
  }

  Future<void> save(CombatFeedbackPreferences value) {
    final operation = _pending.then(
      (_) => database
          .into(database.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: storageKey,
              value: jsonEncode({
                'shake': value.shake,
                'hitPause': value.hitPause,
                'haptics': value.haptics,
                'sfx': value.sfx,
              }),
            ),
          ),
    );
    _pending = operation.then<void>((_) {}, onError: (Object _) {});
    return operation.then<void>((_) {});
  }
}
