import 'package:gunwave/data/models/combat_feedback_preferences.dart';
import 'package:gunwave/repositories/combat_feedback_preferences_repository.dart';

import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gunwave/data/constants/game/game_play_mode.dart';
import 'package:gunwave/data/models/campaign_progress_model.dart';
import 'package:gunwave/data/models/campaign_stage_model.dart';
import 'package:gunwave/data/models/character_model.dart';
import 'package:gunwave/l10n/app_localizations.dart';
import 'package:gunwave/localization/app_locale_controller.dart';
import 'package:gunwave/localization/app_locale_mode.dart';
import 'package:gunwave/repositories/campaign_progress_repository.dart';
import 'package:gunwave/repositories/campaign_repository.dart';
import 'package:gunwave/repositories/character_repository.dart';
import 'package:gunwave/routes.dart';
import 'package:gunwave/views/game/game_view.dart';
import 'package:gunwave/views/game/ui/tiny_swords_mouse_region.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_game.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';

/// Flutter host that supplies data and callbacks to the asset-rendered menu.
class RpgMenuHost extends ConsumerStatefulWidget {
  const RpgMenuHost({required this.initialPage, this.onBack, super.key});

  final RpgMenuPage initialPage;
  final VoidCallback? onBack;

  @override
  ConsumerState<RpgMenuHost> createState() => _RpgMenuHostState();
}

class _RpgMenuHostState extends ConsumerState<RpgMenuHost> {
  late RpgMenuGame _game;
  late RpgMenuSnapshot _snapshot;
  late RpgMenuPage _currentPage;
  late EdgeInsets _safeAreaInsets;
  late Locale _gameLocale;
  bool _reduceMotion = false;
  String? _selectedStageId;
  String? _selectedRoundId;
  GamePlayMode _selectedPlayMode = GamePlayMode.joystick;
  RpgMenuPage? _previousPage;
  RpgMenuPage _loadoutReturnPage = RpgMenuPage.stageBriefing;
  List<CampaignStageModel> _stages = const [];
  CampaignProgressModel _campaignProgress = CampaignProgressModel();
  List<CharacterModel> _ownedHeroes = const [];
  List<CharacterModel> _shopHeroes = const [];
  int _selectedHeroIndex = 0;
  int _gold = 0;
  bool _shopDataUnavailable = false;
  bool _initialized = false;
  bool _replacementScheduled = false;
  Future<void> _heroSelectionWrites = Future.value();
  bool _isLaunchingStage = false;
  bool _heroDataLoaded = false;
  bool _heroDataLoading = false;
  RpgMenuMutation? _pendingMutation;
  String? _pendingHeroId;
  RpgMenuFeedback? _feedback;
  CombatFeedbackPreferences _feedbackPreferences =
      const CombatFeedbackPreferences();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_initialized) {
      _initialized = true;
      _currentPage = widget.initialPage;
      _safeAreaInsets = padding;
      _gameLocale = locale;
      _reduceMotion = reduceMotion;
      _snapshot = _createSnapshot(isLoading: true);
      _game = _createGame(AppLocalizations.of(context)!, _snapshot);
      unawaited(_loadMenuData());
      return;
    }
    if (!_replacementScheduled &&
        (locale != _gameLocale ||
            padding != _safeAreaInsets ||
            reduceMotion != _reduceMotion)) {
      _replacementScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _replacementScheduled = false;
        if (!mounted) return;
        final locale = Localizations.localeOf(context);
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        final padding = MediaQuery.paddingOf(context);
        if (locale == _gameLocale &&
            reduceMotion == _reduceMotion &&
            padding == _safeAreaInsets) {
          return;
        }
        _gameLocale = locale;
        _reduceMotion = reduceMotion;
        _safeAreaInsets = padding;
        _snapshot = _createSnapshot(isLoading: _snapshot.isLoading);
        _replaceGame();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocaleControllerProvider);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        onPointerSignal: (event) {
          if (event is PointerScrollEvent) {
            _game.scrollAt(
              Vector2(event.localPosition.dx, event.localPosition.dy),
              event.scrollDelta.dy != 0
                  ? event.scrollDelta.dy
                  : event.scrollDelta.dx,
            );
          }
        },
        child: TinySwordsMouseRegion(child: GameWidget(game: _game)),
      ),
    );
  }

  Future<void> _loadMenuData() async {
    try {
      _feedbackPreferences = await ref
          .read(combatFeedbackPreferencesProvider)
          .load();
    } catch (error) {
      debugPrint('Unable to load feedback preferences: $error');
    }
    if (!mounted) return;
    try {
      _stages = await ref.read(campaignRepositoryProvider).getStages();
      _campaignProgress = await ref
          .read(campaignProgressRepositoryProvider)
          .getProgress();
      if (_pageNeedsHeroes(widget.initialPage)) {
        await _loadHeroData();
      }
      _selectedStageId ??= _firstUnlockedStageId(_stages);
    } catch (error, stackTrace) {
      debugPrint('Unable to load RPG menu data: $error\n$stackTrace');
    }
    if (!mounted) return;
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
  }

  Future<void> _refreshHeroEconomy() async {
    if (!mounted) return;
    try {
      final repository = ref.read(characterRepoProvider);
      final owned = await repository.getOwnedCharacters();
      final gold = await repository.getGoldBalance();
      if (!mounted) return;
      final selectedId = _snapshot.selectedHero?.id;
      _ownedHeroes = owned;
      _gold = gold;
      final selected = owned.indexWhere((hero) => hero.id == selectedId);
      _selectedHeroIndex = selected < 0 ? 0 : selected;
    } catch (error, stack) {
      _heroDataLoaded = false;
      debugPrint('Unable to refresh hero economy: $error\n$stack');
    }
  }

  RpgMenuSnapshot _createSnapshot({required bool isLoading}) => RpgMenuSnapshot(
    feedbackPreferences: _feedbackPreferences,
    pendingMutation: _pendingMutation,
    pendingHeroId: _pendingHeroId,
    feedback: _feedback,
    stages: List.unmodifiable(_stages),
    ownedHeroes: List.unmodifiable(_ownedHeroes),
    shopHeroes: List.unmodifiable(_shopHeroes),
    clearedStageIds: _campaignProgress.completedStageIds,
    clearedRoundIds: _campaignProgress.completedRoundIds,
    selectedRoundId: _selectedRoundId,
    gold: _gold,
    campaignGold: _campaignProgress.goldBalance,
    campaignStatusPoints: _campaignProgress.statusPointBalance,
    shopDataUnavailable: _shopDataUnavailable,
    selectedHeroIndex: _selectedHeroIndex,
    selectedStageId: _selectedStageId,
    selectedPlayMode: _selectedPlayMode,
    localeMode: ref.read(appLocaleControllerProvider).mode,
    isLoading: isLoading,
  );

  String? _firstUnlockedStageId(List<CampaignStageModel> stages) {
    for (final stage in stages) {
      if (stage.unlockRequirementStageId == null) return stage.id;
    }
    return null;
  }

  RpgMenuGame _createGame(
    AppLocalizations localizations,
    RpgMenuSnapshot data,
  ) => RpgMenuGame(
    snapshot: data,
    reduceMotion: _reduceMotion,
    labels: RpgMenuLabels.fromLocalizations(localizations),
    safeAreaInsets: _safeAreaInsets,
    initialPage: _currentPage,
    showHubBackButton:
        widget.initialPage != RpgMenuPage.homeHub || widget.onBack != null,
    isStandaloneHeroLoadout: widget.initialPage == RpgMenuPage.heroLoadout,
    loadoutBackPage: _loadoutReturnPage,
    actions: RpgMenuActions(
      onFeedbackPreferences: (value) async {
        _feedbackPreferences = value;
        _snapshot = _createSnapshot(isLoading: false);
        _game.updateSnapshot(_snapshot);
        try {
          await ref.read(combatFeedbackPreferencesProvider).save(value);
        } catch (error) {
          debugPrint('Unable to save feedback preferences: $error');
        }
      },
      onSelectRound: (id) {
        _selectedRoundId = id;
        _snapshot = _createSnapshot(isLoading: false);
        _game.updateSnapshot(_snapshot);
      },
      onPageChanged: _onPageChanged,
      onBack: _onBack,
      onLaunchStage: _launchStage,
      onSelectStage: _selectStage,
      onSelectHero: _selectHero,
      onPurchase: _purchase,
      onSelectLocale: _selectLocale,
      onSelectPlayMode: _selectPlayMode,
      onUpgradeHero: _upgradeHero,
    ),
  );

  void _replaceGame() {
    if (!mounted) return;
    setState(() {
      _game = _createGame(AppLocalizations.of(context)!, _snapshot);
    });
  }

  void _onPageChanged(RpgMenuPage page) {
    if (page != _currentPage) {
      if (page == RpgMenuPage.heroLoadout && _currentPage != RpgMenuPage.shop) {
        _loadoutReturnPage = _currentPage;
      }
      _previousPage = _currentPage;
      _feedback = null;
    }
    _currentPage = page;
    _snapshot = _createSnapshot(isLoading: _snapshot.isLoading);
    _game.updateSnapshot(_snapshot);
    if (_pageNeedsHeroes(page) && !_heroDataLoaded) {
      unawaited(_ensureHeroDataLoaded());
    }
  }

  bool _pageNeedsHeroes(RpgMenuPage page) =>
      page == RpgMenuPage.homeHub ||
      page == RpgMenuPage.heroLoadout ||
      page == RpgMenuPage.shop;

  Future<void> _ensureHeroDataLoaded() async {
    if (_heroDataLoaded || _heroDataLoading) return;
    try {
      await _loadHeroData();
    } catch (error, stackTrace) {
      debugPrint('Unable to load hero menu data: $error\n$stackTrace');
    }
    if (!mounted) return;
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
  }

  Future<void> _loadHeroData() async {
    if (_heroDataLoaded || _heroDataLoading) return;
    _heroDataLoading = true;
    try {
      final characterRepository = ref.read(characterRepoProvider);
      final owned = await characterRepository.getOwnedCharacters();
      final catalog = await characterRepository.getCharacters();
      final gold = await characterRepository.getGoldBalance();
      if (!mounted) return;
      final progress = await ref
          .read(campaignProgressRepositoryProvider)
          .getProgress();
      if (!mounted) return;
      final selectedId = _snapshot.selectedHero?.id ?? progress.selectedHeroId;
      _campaignProgress = progress;
      _ownedHeroes = owned;
      _shopHeroes = catalog;
      _gold = gold;
      _shopDataUnavailable = false;
      final persistedHeroIndex = _ownedHeroes.indexWhere(
        (hero) => hero.id == selectedId,
      );
      _selectedHeroIndex = persistedHeroIndex >= 0 ? persistedHeroIndex : 0;
      _heroDataLoaded = true;
    } catch (error, stackTrace) {
      _shopDataUnavailable = true;
      debugPrint('Unable to load local hero data: $error\n$stackTrace');
    } finally {
      _heroDataLoading = false;
    }
  }

  void _selectStage(String stageId) {
    _selectedStageId = stageId;
    _selectedRoundId = null;
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
  }

  Future<void> _selectHero(int index) async {
    if (!mounted || index < 0 || index >= _ownedHeroes.length) return;
    _selectedHeroIndex = index;
    final id = _ownedHeroes[index].id;
    final repository = ref.read(campaignProgressRepositoryProvider);
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
    _heroSelectionWrites = _heroSelectionWrites.then((_) async {
      try {
        await repository.selectHero(id);
      } catch (error, stack) {
        debugPrint('Unable to save selected campaign hero: $error\n$stack');
      }
    });
    await _heroSelectionWrites;
  }

  Future<void> _purchase(CharacterModel character) =>
      _mutateHero(character, RpgMenuMutation.purchase);

  Future<void> _upgradeHero(CharacterModel character, CharacterAttr attr) =>
      _mutateHero(character, RpgMenuMutation.upgrade, attr: attr);

  Future<void> _mutateHero(
    CharacterModel character,
    RpgMenuMutation mutation, {
    CharacterAttr? attr,
  }) async {
    if (!mounted || _pendingMutation != null) return;
    if (mutation == RpgMenuMutation.upgrade && character.sp <= 0) return;
    final repository = ref.read(characterRepoProvider);
    final page = _currentPage;
    _pendingMutation = mutation;
    _pendingHeroId = character.id;
    _feedback = null;
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
    var succeeded = false;
    try {
      succeeded = mutation == RpgMenuMutation.purchase
          ? await repository.buyCharacter(character.id)
          : await repository.updateAttr(character.id, attr!);
      if (succeeded) {
        final owned = await repository.getOwnedCharacters();
        final catalog = await repository.getCharacters();
        final gold = await repository.getGoldBalance();
        if (!mounted) return;
        final progress = await ref
            .read(campaignProgressRepositoryProvider)
            .getProgress();
        if (!mounted) return;
        final selectedId = _snapshot.selectedHero?.id;
        _campaignProgress = progress;
        _ownedHeroes = owned;
        _shopHeroes = catalog;
        _gold = gold;
        _shopDataUnavailable = false;
        final selected = owned.indexWhere((hero) => hero.id == selectedId);
        _selectedHeroIndex = selected < 0 ? 0 : selected;
      }
    } catch (error, stackTrace) {
      if (succeeded) _heroDataLoaded = false;
      debugPrint('Unable to apply local hero mutation: $error\n$stackTrace');
    } finally {
      _pendingMutation = null;
      _pendingHeroId = null;
      if (mounted) {
        // A completion updates data everywhere, but feedback belongs to its source page.
        if (_currentPage == page) {
          _feedback = switch ((mutation, succeeded)) {
            (RpgMenuMutation.purchase, true) =>
              RpgMenuFeedback.purchaseSucceeded,
            (RpgMenuMutation.purchase, false) => RpgMenuFeedback.purchaseFailed,
            (RpgMenuMutation.upgrade, true) => RpgMenuFeedback.upgradeSucceeded,
            (RpgMenuMutation.upgrade, false) => RpgMenuFeedback.upgradeFailed,
          };
        }
        _snapshot = _createSnapshot(isLoading: false);
        _game.updateSnapshot(_snapshot);
      }
    }
  }

  Future<void> _selectLocale(AppLocaleMode mode) async {
    await ref.read(appLocaleControllerProvider).setMode(mode);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
  }

  void _selectPlayMode(GamePlayMode mode) {
    if (_selectedPlayMode == mode) return;
    _selectedPlayMode = mode;
    _snapshot = _createSnapshot(isLoading: false);
    _game.updateSnapshot(_snapshot);
  }

  void _onBack() {
    if (_currentPage == widget.initialPage &&
        widget.initialPage != RpgMenuPage.homeHub) {
      final callback = widget.onBack;
      if (callback != null) {
        callback();
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go(Routes.home);
      }
      return;
    }
    if (_currentPage != RpgMenuPage.homeHub) {
      final destination =
          _currentPage == RpgMenuPage.shop &&
              _previousPage == RpgMenuPage.heroLoadout
          ? RpgMenuPage.heroLoadout
          : RpgMenuPage.homeHub;
      _game.navigate(destination);
      return;
    }
    final callback = widget.onBack;
    if (callback != null) {
      callback();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _launchStage(
    CampaignStageModel stage,
    CharacterModel hero,
  ) async {
    if (!mounted || _isLaunchingStage || _pendingMutation != null) return;
    final round =
        stage.rounds.where((r) => r.id == _selectedRoundId).firstOrNull ??
        stage.rounds
            .where((r) => !_campaignProgress.completedRoundIds.contains(r.id))
            .firstOrNull ??
        stage.rounds.firstOrNull;
    if (round != null && !_snapshot.isRoundUnlocked(stage, round.id)) return;
    _isLaunchingStage = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => GameView(
            campaignStage: stage,
            roundId: round?.id,
            feedbackPreferences: _feedbackPreferences,
            character: hero,
            playMode: _selectedPlayMode,
            onCampaignStageCompleted: (value) async {
              final completion = round == null
                  ? await ref
                        .read(campaignProgressRepositoryProvider)
                        .completeStage(value)
                  : await ref
                        .read(campaignProgressRepositoryProvider)
                        .completeRound(value, round.id);
              _campaignProgress = completion.progress;
              _gold = completion.progress.goldBalance;
              _selectedRoundId = null;
              if (completion.wasFirstCompletion) {
                await _refreshHeroEconomy();
              }
              if (!mounted) return completion;
              _snapshot = _createSnapshot(isLoading: false);
              _game.updateSnapshot(_snapshot);
              return completion;
            },
            onContinueCampaign: _returnToRoundRoadmap,
            onReturnToCampaign: _returnToRoundRoadmap,
          ),
        ),
      );
    } finally {
      _isLaunchingStage = false;
    }
  }

  void _returnToRoundRoadmap() {
    _game.navigate(RpgMenuPage.stageBriefing);
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }
}
