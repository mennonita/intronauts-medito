import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/account/email_link_sheet.dart';
import 'package:medito/views/attention/attention_checkin_screen.dart';
import 'package:medito/views/community/texts_list_view.dart';
import 'package:medito/views/donation/contextual_donation_screen.dart';
import 'package:medito/views/dream_yoga/dream_yoga_hub_screen.dart';
import 'package:medito/views/home/widgets/header/home_header_widget.dart';
import 'package:medito/views/journal/practice_journal_screen.dart';
import 'package:medito/views/journeys/journeys_list_screen.dart';
import 'package:medito/views/legal/policy_viewer_screen.dart';
import 'package:medito/views/settings/help_contact_screen.dart';
import 'package:medito/views/settings/settings_screen.dart';
import 'package:medito/views/social/social_hub_view.dart';
import 'package:medito/views/subscription/paywall_screen.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Quinta pestaña «Más» (B-02): accesos serenos y claros a sadhanas, sanghas,
/// vinculación de correo, apoyo voluntario (cuando esté configurado), ayuda,
/// privacidad/términos y ajustes.
class MoreTabView extends ConsumerWidget {
  const MoreTabView({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final features = ref.watch(featuresProvider);
    final linkedEmail = ref.watch(meProvider).value?.effectiveEmail;
    final showVoluntarySupport =
        donationsEnabled || features.donationUri != null;
    final showMembership =
        !isCasaTibet &&
        canShowPaywall(features: features, isSandbox: false);
    final isEntitled = showMembership
        ? ref.watch(isEntitledMemberProvider)
        : false;

    final practiceItems = <Widget>[
      if (features.journeys)
        _MoreEntryTile(
          key: const ValueKey('more_entry_journeys'),
          icon: Icons.route_outlined,
          title: l10n.moreJourneysTitle,
          subtitle: l10n.moreJourneysSubtitle,
          onTap: () => _push(context, const JourneysListScreen()),
        ),
      if (features.journal)
        _MoreEntryTile(
          key: const ValueKey('more_entry_journal'),
          icon: Icons.edit_note_outlined,
          title: l10n.moreJournalTitle,
          subtitle: l10n.moreJournalSubtitle,
          onTap: () => _push(context, const PracticeJournalScreen()),
        ),
      if (features.dreamYoga)
        _MoreEntryTile(
          key: const ValueKey('more_entry_dream_yoga'),
          icon: Icons.nights_stay_outlined,
          title: l10n.moreDreamYogaTitle,
          subtitle: l10n.moreDreamYogaSubtitle,
          onTap: () => _push(context, const DreamYogaHubScreen()),
        ),
      if (features.signals)
        _MoreEntryTile(
          key: const ValueKey('more_entry_attention'),
          icon: Icons.visibility_outlined,
          title: l10n.moreAttentionTitle,
          subtitle: l10n.moreAttentionSubtitle,
          onTap: () => _push(context, const AttentionCheckinScreen()),
        ),
      if (features.texts)
        _MoreEntryTile(
          key: const ValueKey('more_entry_sadhanas'),
          icon: Icons.menu_book_outlined,
          title: l10n.moreSadhanasTitle,
          subtitle: l10n.moreSadhanasSubtitle,
          onTap: () => _push(context, const TextsListView()),
        ),
      if (features.sanghas || features.hasSocial)
        _MoreEntryTile(
          key: const ValueKey('more_entry_sanghas'),
          icon: Icons.groups_outlined,
          title: l10n.moreSanghasTitle,
          subtitle: l10n.moreSanghasSubtitle,
          onTap: () => _push(context, const SocialHubView()),
        ),
    ];

    final accountItems = <Widget>[
      if (showMembership)
        _MoreEntryTile(
          key: const ValueKey('more_entry_membership'),
          icon: Icons.workspace_premium_outlined,
          title: l10n.moreMembershipTitle,
          subtitle: isEntitled
              ? l10n.moreMembershipActiveSubtitle
              : l10n.moreMembershipSubtitle,
          onTap: () => _push(context, const PaywallScreen()),
        ),
      _MoreEntryTile(
        key: const ValueKey('more_entry_email_link'),
        icon: Icons.alternate_email,
        title: l10n.moreEmailLinkTitle,
        subtitle: linkedEmail != null && linkedEmail.isNotEmpty
            ? l10n.moreEmailLinkedSubtitle(linkedEmail)
            : l10n.moreEmailLinkSubtitle,
        onTap: () => showEmailLinkSheet(context),
      ),
      if (showVoluntarySupport)
        _MoreEntryTile(
          key: const ValueKey('more_entry_donation'),
          icon: Icons.volunteer_activism_outlined,
          title: l10n.moreVoluntarySupportTitle,
          subtitle: l10n.moreVoluntarySupportSubtitle,
          onTap: () => _push(
            context,
            ContextualDonationScreen(donationUri: features.donationUri),
          ),
        ),
    ];

    final supportItems = <Widget>[
      _MoreEntryTile(
        key: const ValueKey('more_entry_help'),
        icon: Icons.help_outline,
        title: l10n.moreHelpContactTitle,
        subtitle: l10n.moreHelpContactSubtitle,
        onTap: () => _push(context, const HelpContactScreen()),
      ),
      _MoreEntryTile(
        key: const ValueKey('more_entry_policies'),
        icon: Icons.privacy_tip_outlined,
        title: l10n.morePrivacyTermsTitle,
        subtitle: l10n.morePrivacyTermsSubtitle,
        onTap: () => _push(context, const PolicyViewerScreen()),
      ),
      _MoreEntryTile(
        key: const ValueKey('more_entry_settings'),
        icon: Icons.settings_outlined,
        title: l10n.settings,
        subtitle: l10n.moreSettingsSubtitle,
        onTap: () => _push(context, const SettingsScreen()),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AdaptivePageBody(
          maxWidth: 760,
          child: CustomScrollView(
            key: const ValueKey('more_tab_view'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                centerTitle: false,
                automaticallyImplyLeading: false,
                backgroundColor: theme.scaffoldBackgroundColor,
                toolbarHeight: 56.0,
                pinned: false,
                elevation: 0.0,
                title: HomeHeaderWidget(greeting: l10n.moreTabTitle),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  padding16,
                  padding8,
                  padding16,
                  MediaQuery.paddingOf(context).bottom + padding24,
                ),
                sliver: SliverList.list(
                  children: [
                    if (practiceItems.isNotEmpty) ...[
                      _SectionHeading(title: l10n.moreSectionPractice),
                      _SectionCard(children: practiceItems),
                      const SizedBox(height: padding16),
                    ],
                    _SectionHeading(title: l10n.moreSectionAccount),
                    _SectionCard(children: accountItems),
                    const SizedBox(height: padding16),
                    _SectionHeading(title: l10n.moreSectionSupport),
                    _SectionCard(children: supportItems),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 8, bottom: 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.2),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _MoreEntryTile extends StatelessWidget {
  const _MoreEntryTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);

    return ListTile(
      minTileHeight: 60,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: padding16,
        vertical: 6,
      ),
      leading: Icon(icon, color: context.brandAccent),
      title: Text(title, style: theme.textTheme.titleMedium),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
