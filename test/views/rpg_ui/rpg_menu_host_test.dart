import 'dart:async';

import 'package:drift/native.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/data/constants/game/game_play_mode.dart';
import 'package:gunwave/data/data_sources/local/campaign_content_data_source.dart';
import 'package:gunwave/data/data_sources/local/character_local_data_source.dart';
import 'package:gunwave/data/models/character_model.dart';
import 'package:gunwave/data/data_sources/local/character_catalog_data_source.dart';
import 'package:gunwave/data/data_sources/local/campaign_hero_catalog.dart';
import 'package:gunwave/data/data_sources/local/campaign_progress_local_data_source.dart';
import 'package:gunwave/data/data_sources/local/local_game_data_seeder.dart';
import 'package:gunwave/data/database/app_database.dart';
import 'package:gunwave/data/models/campaign_stage_model.dart';
import 'package:gunwave/data/models/reward_model.dart';
import 'package:gunwave/l10n/app_localizations.dart';
import 'package:gunwave/localization/app_locale_controller.dart';
import 'package:gunwave/repositories/campaign_progress_repository.dart';
import 'package:gunwave/repositories/campaign_repository.dart';
import 'package:gunwave/repositories/character_repository.dart';
import 'package:gunwave/theme/theme_provider.dart';
import 'package:gunwave/views/game/game_view.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_game.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_host.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';

import 'rpg_menu_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<CampaignStageModel> bundledStages;
  late CharacterCatalogContent characterCatalog;

  setUpAll(() async {
    bundledStages = await AssetCampaignContentDataSource().loadStages();
    characterCatalog = await AssetCharacterCatalogDataSource().loadCatalog();
  });

  Future<AppDatabase> createDatabase() async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    await LocalGameDataSeeder(
      database,
      contentDataSource: _StaticCampaignContentDataSource(bundledStages),
      characterCatalogDataSource: _StaticCharacterCatalogDataSource(
        characterCatalog,
      ),
    ).seed();
    return database;
  }

  List<Override> appOverrides(AppDatabase database) => [
    appDatabaseProvider.overrideWithValue(database),
    themeProvider.overrideWith((ref) => ThemeProvider.forTesting()),
    appLocaleControllerProvider.overrideWith(
      (ref) => AppLocaleController(database),
    ),
  ];

  testWidgets('Campaign menu host renders database progress through Flame', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = await createDatabase();
    addTearDown(database.close);
    final progressRepository = CampaignProgressRepository(
      CampaignProgressLocalDataSource(database),
    );
    await progressRepository.completeStage(
      const CampaignStageModel(
        id: 'stage_1',
        rewards: [
          RewardModel(type: RewardType.gold, amount: 100),
          RewardModel(type: RewardType.sp, amount: 25),
        ],
      ),
    );
    expect(
      (await progressRepository.getProgress()).completedStageIds,
      contains('stage_1'),
    );
    final container = ProviderContainer(overrides: appOverrides(database));
    addTearDown(container.dispose);
    expect(
      await container.read(campaignRepositoryProvider).getStages(),
      isNotEmpty,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RpgMenuHost(initialPage: RpgMenuPage.campaignMap),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(GameWidget<RpgMenuGame>), findsOneWidget);
    expect(find.byType(Text), findsNothing);
    final game = tester
        .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
        .game!;
    expect(game.snapshot.clearedStageIds, {'stage_1'});
    expect(game.snapshot.campaignGold, 100);
    expect(game.snapshot.campaignStatusPoints, 25);
  });

  testWidgets('local Hub loads the seeded starter and campaign', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = await createDatabase();
    addTearDown(database.close);
    final container = ProviderContainer(overrides: appOverrides(database));
    addTearDown(container.dispose);
    expect(
      await container.read(campaignRepositoryProvider).getStages(),
      isNotEmpty,
    );
    expect(
      await container.read(characterRepoProvider).getOwnedCharacters(),
      hasLength(1),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RpgMenuHost(initialPage: RpgMenuPage.homeHub),
        ),
      ),
    );
    var game = tester
        .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
        .game!;
    for (var frame = 0; frame < 20 && game.snapshot.isLoading; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      game = tester
          .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
          .game!;
    }
    expect(game.snapshot.isLoading, isFalse);
    expect(game.snapshot.ownedHeroes, hasLength(1));
    expect(game.snapshot.selectedHero?.id, CampaignHeroCatalog.starter.id);
    expect(game.snapshot.shopHeroes, hasLength(8));

    game.actions.onSelectHero(0);
    await tester.pump();
    await tester.pump();
    game = tester
        .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
        .game!;
    expect(game.snapshot.ownedHeroes, hasLength(1));
    expect(game.snapshot.selectedHero?.id, CampaignHeroCatalog.starter.id);
  });

  testWidgets('Selected input mode is used when launching a campaign stage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = await createDatabase();
    addTearDown(database.close);
    final container = ProviderContainer(overrides: appOverrides(database));
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RpgMenuHost(initialPage: RpgMenuPage.settings),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    var game = tester
        .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
        .game!;
    final retainedGame = game;
    final retainedRoute = game.router.currentRoute;
    game.actions.onSelectPlayMode(GamePlayMode.keyboard);
    await tester.pump();

    game = tester
        .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
        .game!;
    expect(identical(game, retainedGame), isTrue);
    expect(identical(game.router.currentRoute, retainedRoute), isTrue);
    for (final mode in [
      GamePlayMode.joystick,
      GamePlayMode.gesture,
      GamePlayMode.keyboard,
    ]) {
      game.actions.onSelectPlayMode(mode);
      await tester.pump();
      final current = tester
          .widget<GameWidget<RpgMenuGame>>(find.byType(GameWidget<RpgMenuGame>))
          .game!;
      expect(identical(current, retainedGame), isTrue);
      expect(current.snapshot.selectedPlayMode, mode);
    }
    expect(game.snapshot.selectedPlayMode, GamePlayMode.keyboard);
    game.actions.onLaunchStage(testCampaignStage(), testHero());
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<GameView>(find.byType(GameView)).playMode,
      GamePlayMode.keyboard,
    );
  });
  for (final mutation in RpgMenuMutation.values) {
    for (final outcome in [
      'success',
      'refreshFailure',
      'false',
      'exception',
      'dispose',
    ]) {
      testWidgets(
        '${mutation.name} guards repeated taps and handles $outcome',
        (tester) async {
          tester.view.physicalSize = const Size(844, 390);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final database = await createDatabase();
          addTearDown(database.close);
          final repository = _ControlledCharacterRepository(database);
          final container = ProviderContainer(
            overrides: [
              ...appOverrides(database),
              characterRepoProvider.overrideWithValue(repository),
            ],
          );
          addTearDown(container.dispose);
          final page = mutation == RpgMenuMutation.purchase
              ? RpgMenuPage.shop
              : RpgMenuPage.heroLoadout;
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: RpgMenuHost(initialPage: page),
              ),
            ),
          );
          RpgMenuGame current() => tester
              .widget<GameWidget<RpgMenuGame>>(
                find.byType(GameWidget<RpgMenuGame>),
              )
              .game!;
          for (
            var frame = 0;
            frame < 40 && current().snapshot.isLoading;
            frame++
          ) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          final game = current();
          Future<void> activate() => mutation == RpgMenuMutation.purchase
              ? game.actions.onPurchase(testHero(id: 'new_hero'))
              : game.actions.onUpgradeHero(testHero(), CharacterAttr.hp);
          final first = activate();
          await activate();
          await tester.pump();
          expect(repository.calls, 1);
          expect(current().snapshot.pendingMutation, mutation);
          expect(current().snapshot.feedback, isNull);
          if (outcome == 'dispose') {
            await tester.pumpWidget(const SizedBox.shrink());
          }
          if (outcome == 'exception') {
            repository.pending.completeError(StateError('controlled failure'));
          } else {
            repository.failRefresh = outcome == 'refreshFailure';
            repository.pending.complete(
              outcome == 'success' || repository.failRefresh,
            );
          }
          await first;
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (outcome != 'dispose') {
            expect(current().snapshot.pendingMutation, isNull);
            final expected = switch ((
              mutation,
              outcome == 'success' || outcome == 'refreshFailure',
            )) {
              (RpgMenuMutation.purchase, true) =>
                RpgMenuFeedback.purchaseSucceeded,
              (RpgMenuMutation.purchase, false) =>
                RpgMenuFeedback.purchaseFailed,
              (RpgMenuMutation.upgrade, true) =>
                RpgMenuFeedback.upgradeSucceeded,
              (RpgMenuMutation.upgrade, false) => RpgMenuFeedback.upgradeFailed,
            };
            expect(current().snapshot.feedback, expected);
            expect(
              current().snapshot.gold,
              outcome == 'success' && mutation == RpgMenuMutation.purchase
                  ? 50
                  : 100,
            );
            if (outcome == 'success' && mutation == RpgMenuMutation.upgrade) {
              expect(current().snapshot.selectedHero!.hp, 101);
              expect(current().snapshot.selectedHero!.sp, 0);
            }
            await tester.pumpWidget(const SizedBox.shrink());
          }
        },
      );
    }
  }
}

class _StaticCampaignContentDataSource implements CampaignContentDataSource {
  const _StaticCampaignContentDataSource(this._stages);

  final List<CampaignStageModel> _stages;

  @override
  Future<List<CampaignStageModel>> loadStages() async => _stages;
}

class _StaticCharacterCatalogDataSource implements CharacterCatalogDataSource {
  const _StaticCharacterCatalogDataSource(this._catalog);

  final CharacterCatalogContent _catalog;

  @override
  Future<CharacterCatalogContent> loadCatalog() async => _catalog;
}

class _ControlledCharacterRepository extends CharacterRepository {
  _ControlledCharacterRepository(AppDatabase database)
    : super(CharacterLocalDataSource(database)) {
    ownedCharacters = [testHero()];
  }
  final pending = Completer<bool>();
  var calls = 0;
  var balance = 100;
  bool failRefresh = false;
  @override
  Future<List<CharacterModel>> getOwnedCharacters() async {
    if (failRefresh) throw StateError('controlled refresh failure');
    return ownedCharacters;
  }

  @override
  Future<List<CharacterModel>> getCharacters() async => [
    testHero(),
    testHero(id: 'new_hero'),
  ];
  @override
  Future<int> getGoldBalance() async => balance;
  @override
  Future<bool> buyCharacter(String characterId) async {
    calls++;
    final result = await pending.future;
    if (result) {
      ownedCharacters = [...ownedCharacters, testHero(id: characterId)];
      balance -= 50;
    }
    return result;
  }

  @override
  Future<bool> updateAttr(String id, CharacterAttr attr) async {
    calls++;
    final result = await pending.future;
    if (result) ownedCharacters = [testHero().copyWith(hp: 101, sp: 0)];
    return result;
  }
}
