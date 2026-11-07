import 'package:flame_test/flame_test.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunwave/views/game/ui/components/ability_badge_component.dart';
import 'package:gunwave/views/game/ui/components/asset_button_component.dart';
import 'package:gunwave/views/game/ui/components/combat_hud_component.dart';

import 'campaign_ui_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithFlameGame('HUD uses a neutral badge when ability style is unknown', (
    game,
  ) async {
    final hud = await CombatHudComponent.load(
      game.images,
      labels: testCampaignUiLabels(),
      safeAreaInsets: EdgeInsets.zero,
      showAbility: true,
      showKeyboardGuide: false,
      onPause: () {},
      onActivateAbility: () {},
    );
    await game.ensureAdd(hud);

    final button = hud.children.whereType<AssetButtonComponent>().last;
    expect(button.children.whereType<AbilityBadgeComponent>(), hasLength(1));
  });
}
