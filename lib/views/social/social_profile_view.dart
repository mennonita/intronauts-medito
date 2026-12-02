import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/social/social_gate.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// «Mi perfil de comunidad»: nombre, código de miembro, cambiar nombre,
/// personas bloqueadas y «Salir de la comunidad».
class SocialProfileView extends ConsumerStatefulWidget {
  const SocialProfileView({super.key});

  @override
  ConsumerState<SocialProfileView> createState() => _SocialProfileViewState();
}

class _SocialProfileViewState extends ConsumerState<SocialProfileView> {
  bool _leaving = false;

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await confirmSocialDialog(
      context,
      title: l10n.socialLeaveConfirmTitle,
      body: l10n.socialLeaveConfirmBody,
      confirm: l10n.socialLeaveConfirm,
      confirmKey: const ValueKey('social_leave_confirm'),
    );
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await ref.read(socialProfileProvider.notifier).leave();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.socialLeft)));
      if (navigator.mounted) navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _leaving = false);
      showSocialSnack(context, socialErrorMessage(context, e));
    }
  }

  Future<void> _unblock(BlockedMember member) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(socialActionsProvider).setBlock(member.userId, on: false);
      if (mounted) showSocialSnack(context, l10n.socialUnblocked(member.name));
    } catch (e) {
      if (mounted) showSocialSnack(context, socialErrorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);
    final profile = ref.watch(socialProfileProvider).value;
    final blocks = ref.watch(socialBlocksProvider);
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.socialProfileTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.socialProfileTitle)),
      body: AdaptivePageBody(
        maxWidth: 640,
        child: ListView(
          key: const ValueKey('social_profile'),
          padding: const EdgeInsets.all(padding16),
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    profile.name ?? '',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                if (profile.verified) ...[
                  const SizedBox(width: padding8),
                  Icon(
                    Icons.verified_outlined,
                    color: context.brandAccent,
                    semanticLabel: l10n.socialVerified,
                  ),
                ],
              ],
            ),
            if (profile.verified)
              Text(
                l10n.socialVerified,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            if (profile.memberCode != null) ...[
              const SizedBox(height: padding16),
              SelectableText(
                l10n.socialMemberCode(profile.memberCode!),
                key: const ValueKey('social_member_code'),
                style: theme.textTheme.titleMedium,
              ),
              Text(
                l10n.socialMemberCodeHelp,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: padding16),
            const _MutedNotice(),
            OutlinedButton.icon(
              key: const ValueKey('social_change_name'),
              onPressed: _leaving
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SocialNameSetupView(
                          title: l10n.socialRenameTitle,
                          profile: profile,
                          rename: true,
                        ),
                      ),
                    ),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.socialRenameTitle),
            ),
            const SizedBox(height: padding24),
            Text(l10n.socialBlockedPeople, style: theme.textTheme.titleMedium),
            ...blocks.when(
              data: (members) => members.isEmpty
                  ? [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: padding8),
                        child: Text(
                          l10n.socialNoBlockedPeople,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ),
                    ]
                  : [
                      for (final member in members)
                        ListTile(
                          key: ValueKey('social_blocked_${member.userId}'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(member.name),
                          trailing: TextButton(
                            key: ValueKey('social_unblock_${member.userId}'),
                            onPressed: () => _unblock(member),
                            child: Text(l10n.socialUnblock),
                          ),
                        ),
                    ],
              error: (e, _) => [
                TextButton(
                  onPressed: () => ref.invalidate(socialBlocksProvider),
                  child: Text(l10n.socialLoadError),
                ),
              ],
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(padding16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            ),
            const SizedBox(height: padding24),
            TextButton.icon(
              key: const ValueKey('social_leave'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: _leaving ? null : _leave,
              icon: const Icon(Icons.logout),
              label: Text(l10n.socialLeave),
            ),
          ],
        ),
      ),
    );
  }
}

class _MutedNotice extends ConsumerWidget {
  const _MutedNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(socialProfileProvider).value;
    if (profile == null || !profile.isMuted) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final until = profile.sanction?.until;
    return Padding(
      padding: const EdgeInsets.only(bottom: padding16),
      child: Text(
        until == null
            ? l10n.socialMutedBannerNoDate
            : l10n.socialMutedBanner(socialDate(context, until)),
      ),
    );
  }
}
