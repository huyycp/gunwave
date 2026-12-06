import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:gunwave/data/constants/game/game_menu_style.dart';
import 'package:gunwave/data/data_sources/local/campaign_hero_catalog.dart';
import 'package:gunwave/data/models/character_model.dart';
import 'package:gunwave/theme/app_typography.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/asset_panel_component.dart';
import 'package:gunwave/views/rpg_ui/scenes/rpg_menu_scene.dart';
import 'package:gunwave/views/rpg_ui/components/scrollable_menu_content.dart';
import 'package:gunwave/views/rpg_ui/rpg_menu_models.dart';

/// A clipped scrolling catalog with fixed wallet and navigation.
class ShopScene extends RpgMenuScene {
  ShopScene({
    required super.snapshot,
    required super.labels,
    required super.actions,
    required super.safeAreaInsets,
    required super.onNavigate,
  });

  late final AssetPanelComponent _panel;
  late final TextComponent<SpriteFontRenderer> _title, _balance, _status;
  late final AssetButtonComponent _backButton;
  final List<_ShopCard> _cards = [];
  final scrollContent = ScrollableMenuContent();
  int get catalogCount => _cards.length;
  Iterable<String> get visibleHeroIds => _cards
      .where((card) {
        final rect = card.panel.toRect();
        return rect.bottom > scrollContent.offset &&
            rect.top < scrollContent.offset + scrollContent.height;
      })
      .map((card) => card.character.id);

  bool _isOwned(CharacterModel character) => snapshot.ownedHeroes.any(
    (hero) =>
        hero.id == character.id ||
        (hero.id == CampaignHeroCatalog.starter.id &&
            character.filename == CampaignHeroCatalog.starter.filename),
  );

  @override
  Future<void> loadScene() async {
    _panel = addPanel(Vector2.all(1));
    _title = addText(labels.shop, fontSize: AppTypography.headlineMediumSize);
    _balance = addText(
      '${labels.gold}: ${snapshot.gold}',
      fontSize: AppTypography.titleMediumSize,
    );
    _status = addText('', fontSize: AppTypography.bodyMediumSize);
    _backButton = await addButton(
      labels.back,
      actions.onBack,
      buttonSize: Vector2(100, 52),
    );
    add(scrollContent);
    await _rebuildCards();
  }

  Future<void> _rebuildCards() async {
    for (final child in scrollContent.content.children.toList()) {
      child.removeFromParent();
    }
    _cards.clear();
    for (final character in snapshot.shopHeroes) {
      final panel = addPanel(Vector2.all(1));
      final preview = await loadHeroPreview(character, size: Vector2.all(92));
      final name = addText(
        character.name,
        fontSize: AppTypography.titleMediumSize,
      );
      final price = addText(
        '',
        fontSize: AppTypography.labelLargeSize,
        accent: true,
      );
      final hint = addText(
        '',
        fontSize: AppTypography.bodySmallSize,
        muted: true,
      );
      final owned = _isOwned(character);
      final busy = snapshot.pendingHeroId == character.id;
      final button = await addButton(
        busy
            ? labels.loading
            : owned
            ? labels.owned
            : labels.buy,
        () => actions.onPurchase(character),
        buttonSize: Vector2(142, 48),
        enabled:
            !snapshot.isLoading &&
            snapshot.pendingMutation == null &&
            !owned &&
            snapshot.gold >= character.price,
      );
      for (final component in [
        panel,
        if (preview != null) preview,
        name,
        price,
        hint,
        button,
      ]) {
        component.removeFromParent();
        scrollContent.content.add(component);
      }
      _cards.add(
        _ShopCard(character, panel, preview, name, price, hint, button, owned),
      );
    }
    if (!isRemoving && !isRemoved && size.x > 0 && size.y > 0) {
      layoutScene();
    }
  }

  @override
  void applySnapshot(RpgMenuSnapshot value) {
    final catalogChanged =
        _cards.length != value.shopHeroes.length ||
        Iterable.generate(
          _cards.length,
          (i) => _cards[i].character.id != value.shopHeroes[i].id,
        ).any((changed) => changed);
    super.applySnapshot(value);
    if (!isLoaded) return;
    if (catalogChanged) {
      unawaited(_rebuildCards());
      return;
    }
    for (final card in _cards) {
      final owned = _isOwned(card.character);
      card.button
        ..label = value.pendingHeroId == card.character.id
            ? labels.loading
            : owned
            ? labels.owned
            : labels.buy
        ..enabled =
            !value.isLoading &&
            value.pendingMutation == null &&
            !owned &&
            value.gold >= card.character.price;
    }
    layoutScene();
  }

  @override
  void layoutScene() {
    final bounds = contentBounds;
    final scale = uiScale;
    final inset = GameMenuStyle.contentInset * scale;
    final gap = GameMenuStyle.shopCardGap * scale;
    final width = math.min(
      bounds.width * GameMenuStyle.shopWidthRatio,
      GameMenuStyle.shopMaxWidth * scale,
    );
    final height = math.min(
      bounds.height * GameMenuStyle.shopHeightRatio,
      GameMenuStyle.shopMaxHeight * math.max(1, scale),
    );
    final left = bounds.center.dx - width / 2;
    final top = bounds.center.dy - height / 2;
    final narrow = width < GameMenuStyle.stackedContentWidth;
    final header =
        (narrow && bounds.height > bounds.width ? 112.0 : 64.0) * scale;
    _panel
      ..size = Vector2(width, height)
      ..position = Vector2(left, top);
    _title.position = Vector2(bounds.center.dx, top + 28 * scale);
    fitText(_title, labels.shop, narrow ? width - 32 * scale : width * 0.4);
    _backButton
      ..size = Vector2((narrow ? 96 : 116) * scale, math.max(48, 48 * scale))
      ..position = Vector2(
        left + inset,
        top + (header > 64 * scale ? 54 : 8) * scale,
      )
      ..anchor = Anchor.topLeft;
    _balance.position = Vector2(
      left + width - inset,
      top + (header > 64 * scale ? 78 : 32) * scale,
    );
    _balance.anchor = Anchor.centerRight;
    fitText(_balance, '${labels.gold}: ${snapshot.gold}', width * 0.36);
    final status = snapshot.isLoading
        ? labels.loading
        : snapshot.shopDataUnavailable
        ? labels.shopUnavailable
        : _cards.isEmpty
        ? labels.noCharacters
        : snapshot.feedbackLabel(labels);
    fitText(_status, status, width - inset * 2);
    _status.position = Vector2(bounds.center.dx, top + header + 12);
    final statusHeight = 32.0 * scale;
    final footerHeight = 12.0 * scale;
    final contentTop = top + header + statusHeight;
    final contentHeight = math.max(
      1.0,
      height - header - statusHeight - footerHeight,
    );
    final columnsForWidth = math.max(
      1,
      ((width - inset * 2 + gap) / (GameMenuStyle.minimumShopCardWidth + gap))
          .floor(),
    );
    final columns = _cards.isEmpty
        ? 1
        : math.min(
            GameMenuStyle.maximumShopCardColumns,
            math.min(_cards.length, columnsForWidth),
          );
    final rows = _cards.isEmpty ? 0 : (_cards.length / columns).ceil();
    scrollContent
      ..position = Vector2(left + inset, contentTop)
      ..size = Vector2(width - inset * 2, contentHeight);
    final rowHeight = rows == 0
        ? 0.0
        : math.max(
            GameMenuStyle.minimumShopCardHeight * scale,
            math.min(
              contentHeight / rows,
              GameMenuStyle.preferredShopCardHeight * scale,
            ),
          );
    scrollContent.extent = rows == 0 ? 0 : rows * (rowHeight + gap) - gap;
    scrollContent.scrollTo(scrollContent.offset);
    final cardWidth = (width - inset * 2 - gap * (columns - 1)) / columns;
    final cardHeight = rowHeight;
    for (var index = 0; index < _cards.length; index++) {
      final card = _cards[index];
      final local = index;
      card.button.responsiveTextScale = scale;
      card.panel.isVisible = true;
      card.button.isVisible = true;
      card.preview?.scale.setAll(1);
      final x = (local % columns) * (cardWidth + gap);
      final y = (local ~/ columns) * (cardHeight + gap);
      final center = x + cardWidth / 2;
      card.panel
        ..size = Vector2(cardWidth, cardHeight)
        ..position = Vector2(x, y);
      final shortfall =
          !_isOwned(card.character) && card.character.price > snapshot.gold;
      final buttonHeight = math.max(
        GameMenuStyle.actionHeight,
        GameMenuStyle.actionHeight * scale,
      );
      final textGap = GameMenuStyle.actionGap * scale;
      final nameSlot = 28 * scale;
      final priceSlot = 24 * scale;
      final hintSlot = shortfall ? 20 * scale : 0.0;
      final artTop = GameMenuStyle.contentInset * scale / 2;
      final previewHeight = math.max(
        32 * scale,
        cardHeight -
            artTop -
            nameSlot -
            textGap -
            priceSlot -
            (shortfall ? hintSlot + textGap : 0) -
            buttonHeight -
            12 * scale,
      );
      card.preview
        ?..size = Vector2.all(math.min(cardWidth * 0.72, previewHeight))
        ..position = Vector2(center, y + artTop + previewHeight / 2);
      card.name.position = Vector2(
        center,
        y + artTop + previewHeight + nameSlot / 2,
      );
      fitText(card.name, card.character.name, cardWidth - 16 * scale);
      final buttonTop = cardHeight - buttonHeight - 10 * scale;
      final hintY = buttonTop - 8 * scale - hintSlot / 2;
      final priceY = shortfall
          ? hintY - hintSlot / 2 - textGap - priceSlot / 2
          : buttonTop - 8 * scale - priceSlot / 2;
      card.price.position = Vector2(center, y + priceY);
      fitText(
        card.price,
        '${card.character.price} ${labels.gold}',
        cardWidth - 16 * scale,
      );
      card.hint.position = Vector2(center, y + hintY);
      fitText(
        card.hint,
        shortfall
            ? labels.goldShortfall(card.character.price - snapshot.gold)
            : '',
        cardWidth - 16 * scale,
      );
      card.button
        ..size = Vector2(
          math.min(176 * scale, cardWidth - 16 * scale),
          buttonHeight,
        )
        ..position = Vector2(center, y + buttonTop + buttonHeight / 2)
        ..anchor = Anchor.center;
    }
  }
}

class _ShopCard {
  const _ShopCard(
    this.character,
    this.panel,
    this.preview,
    this.name,
    this.price,
    this.hint,
    this.button,
    this.owned,
  );
  final CharacterModel character;
  final AssetPanelComponent panel;
  final SpriteAnimationComponent? preview;
  final TextComponent<SpriteFontRenderer> name, price, hint;
  final AssetButtonComponent button;
  final bool owned;
}
