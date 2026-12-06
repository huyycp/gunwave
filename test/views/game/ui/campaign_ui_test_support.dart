import 'package:gunwave/views/game/ui/campaign_ui_labels.dart';

CampaignUiLabels testCampaignUiLabels() => CampaignUiLabels(
  health: 'HP',
  specialAbility: 'Special',
  ready: 'Ready',
  paused: 'Paused',
  resume: 'Resume',
  exitStage: 'Exit stage',
  exitConfirmation: 'Leave this stage?',
  completed: 'Completed',
  failed: 'Failed',
  rewards: 'Rewards',
  rewardsAlreadyClaimed: 'First clear rewards already claimed',
  progressSaveFailed: 'Progress could not be saved',
  retry: 'Retry',
  continueCampaign: 'Continue',
  campaign: 'Campaign',
  keyboardGuide: 'WASD: Move',
  keyboardAbilityGuide: 'WASD: Move, K: Special',
  gestureInputUnavailable: 'Gesture input unavailable',
  abilityCooldown: (seconds) => 'Ready in ${seconds}s',
  abilityActive: (seconds) => 'Active ${seconds}s',
);
