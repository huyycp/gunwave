import 'package:gunwave/data/models/combat_feedback_preferences.dart';
import 'package:gunwave/repositories/combat_feedback_preferences_repository.dart';

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/data/data_sources/local/campaign_content_data_source.dart';
import 'package:gunwave/data/data_sources/local/campaign_hero_catalog.dart';
import 'package:gunwave/data/data_sources/local/campaign_progress_local_data_source.dart';
import 'package:gunwave/data/data_sources/local/local_game_data_seeder.dart';
import 'package:gunwave/data/database/app_database.dart';
import 'package:gunwave/repositories/campaign_repository.dart';
import 'package:gunwave/data/data_sources/local/database_campaign_content_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late CampaignProgressLocalDataSource dataSource;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await LocalGameDataSeeder(
      database,
      contentDataSource: AssetCampaignContentDataSource(),
    ).seed();
    dataSource = CampaignProgressLocalDataSource(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('feedback preferences persist and later rapid writes win', () async {
    final repository = CombatFeedbackPreferencesRepository(database);
    expect((await repository.load()).haptics, isFalse);
    expect((await repository.load()).sfx, isTrue);
    await Future.wait([
      repository.save(const CombatFeedbackPreferences(shake: 2)),
      repository.save(
        const CombatFeedbackPreferences(
          shake: 0,
          hitPause: false,
          haptics: true,
          sfx: false,
        ),
      ),
    ]);
    final restored = await CombatFeedbackPreferencesRepository(database).load();
    expect(restored.shake, 0);
    expect(restored.hitPause, isFalse);
    expect(restored.haptics, isTrue);
    expect(restored.sfx, isFalse);
  });

  test(
    'schema 1 migration preserves rewards and backfills round clears',
    () async {
      final dir = await Directory.systemTemp.createTemp('gunwave-migration-');
      final file = File('${dir.path}/progress.sqlite');
      final original = AppDatabase.forTesting(NativeDatabase(file));
      await LocalGameDataSeeder(
        original,
        contentDataSource: AssetCampaignContentDataSource(),
      ).seed();
      final source = CampaignProgressLocalDataSource(original);
      final stage = await CampaignRepository(
        DriftCampaignContentDataSource(original),
      ).getStage('stage_1');
      final completion = await source.completeStage(stage);
      await original.customStatement('DROP TABLE campaign_round_clears');
      await original.customStatement('PRAGMA user_version = 1');
      await original.close();
      final migrated = AppDatabase.forTesting(NativeDatabase(file));
      try {
        final progress = await CampaignProgressLocalDataSource(migrated).load();
        expect(
          progress.completedRoundIds,
          stage.rounds.map((r) => r.id).toSet(),
        );
        expect(progress.goldBalance, completion.progress.goldBalance);
        expect(progress.selectedHeroId, completion.progress.selectedHeroId);
      } finally {
        await migrated.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'round clears unlock in order and grant rewards only once at the end',
    () async {
      final stage = await CampaignRepository(
        DriftCampaignContentDataSource(database),
      ).getStage('stage_1');
      await expectLater(
        dataSource.completeRound(stage, stage.rounds.last.id),
        throwsStateError,
      );
      await expectLater(
        dataSource.completeRound(stage, 'foreign'),
        throwsArgumentError,
      );
      for (var i = 0; i < stage.rounds.length; i++) {
        final result = await dataSource.completeRound(
          stage,
          stage.rounds[i].id,
        );
        expect(result.progress.completedRoundIds, contains(stage.rounds[i].id));
        expect(result.wasFirstCompletion, i == stage.rounds.length - 1);
        if (i < stage.rounds.length - 1) {
          expect(result.progress.goldBalance, 0);
          expect(result.progress.completedStageIds, isEmpty);
        }
      }
      final balance = (await dataSource.load()).goldBalance;
      final repeats = await Future.wait([
        dataSource.completeRound(stage, stage.rounds.last.id),
        dataSource.completeRound(stage, stage.rounds.last.id),
      ]);
      expect(repeats.every((r) => !r.wasFirstCompletion), isTrue);
      expect((await dataSource.load()).goldBalance, balance);
    },
  );

  test(
    'starts with empty progress, zero balances, and the starter selected',
    () async {
      final progress = await dataSource.load();

      expect(progress.completedStageIds, isEmpty);
      expect(progress.selectedHeroId, CampaignHeroCatalog.starter.id);
      expect(progress.goldBalance, 0);
      expect(progress.statusPointBalance, 0);
    },
  );

  test('clears a stage and updates local balances atomically', () async {
    final stage = await CampaignRepository(
      DriftCampaignContentDataSource(database),
    ).getStage('stage_1');

    final result = await dataSource.completeStage(stage);
    final restored = await dataSource.load();

    expect(result.wasFirstCompletion, isTrue);
    expect(restored.completedStageIds, {'stage_1'});
    expect(restored.goldBalance, 100);
    expect(restored.statusPointBalance, 25);
    expect(
      (await database.select(database.playerStates).getSingle()).gold,
      100,
    );
    expect(
      await database.select(database.campaignStageClears).get(),
      hasLength(1),
    );
  });

  test('repeated stage clear does not issue the reward twice', () async {
    final stage = await CampaignRepository(
      DriftCampaignContentDataSource(database),
    ).getStage('stage_1');
    await dataSource.completeStage(stage);

    final replay = await dataSource.completeStage(stage);
    final restored = await dataSource.load();

    expect(replay.wasFirstCompletion, isFalse);
    expect(restored.goldBalance, 100);
    expect(restored.statusPointBalance, 25);
  });

  test('only an owned hero can become the selected hero', () async {
    await expectLater(
      dataSource.selectHero('missing_hero'),
      throwsArgumentError,
    );

    final selected = await dataSource.selectHero(
      CampaignHeroCatalog.starter.id,
    );
    expect(selected.selectedHeroId, CampaignHeroCatalog.starter.id);
  });
}
