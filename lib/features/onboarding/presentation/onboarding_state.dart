import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/startup.dart';
import '../../ai_providers/presentation/ai_state.dart';
import '../../chat/presentation/chat_state.dart';
import '../../servers/presentation/server_sessions.dart';
import '../../settings/domain/settings_repository.dart';

/// Où en est l'utilisateur dans les premiers pas.
final onboardingProvider =
    NotifierProvider<OnboardingController, OnboardingStage>(
      OnboardingController.new,
    );

class OnboardingController extends Notifier<OnboardingStage> {
  @override
  OnboardingStage build() =>
      ref.watch(startupProvider).value?.onboarding ?? OnboardingStage.done;

  /// Un enregistrement raté n'a qu'un effet : revoir les premiers pas.
  Future<void> move(OnboardingStage stage) async {
    state = stage;
    await ref.read(settingsRepositoryProvider).writeOnboarding(stage);
  }
}

enum FirstStep { key, server, chat }

/// Étapes déjà faites, `null` tant que l'app ne le sait pas.
final firstStepsDoneProvider = Provider.autoDispose<Set<FirstStep>?>((ref) {
  final keys = ref.watch(aiConfigsProvider).value;
  final servers = ref.watch(serverSessionsProvider).value;
  final chats = ref.watch(conversationsProvider((search: '', limit: 1))).value;
  if (keys == null || servers == null || chats == null) return null;
  return {
    if (keys.isNotEmpty) FirstStep.key,
    if (servers.isNotEmpty) FirstStep.server,
    // Une conversation prend un titre à son premier message.
    if (chats.any((chat) => chat.conversation.title.isNotEmpty)) FirstStep.chat,
  };
});
