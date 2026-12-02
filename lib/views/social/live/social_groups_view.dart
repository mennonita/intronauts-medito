import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/social/live/social_groups_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/social/live/social_chat_view.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Grupos de la comunidad: los míos primero, con sus mensajes sin leer, y
/// los demás con «Unirme» (con código cuando el grupo lo pide).
class SocialGroupsView extends ConsumerStatefulWidget {
  const SocialGroupsView({super.key});

  @override
  ConsumerState<SocialGroupsView> createState() => _SocialGroupsViewState();
}

class _SocialGroupsViewState extends ConsumerState<SocialGroupsView> {
  /// Grupos con un «Unirme» en camino.
  final _joining = <String>{};

  Future<void> _refresh() => ref.read(socialGroupsProvider.notifier).refresh();

  Future<void> _open(SocialGroup group) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SocialChatView(group: group)),
    );
    // Al volver, los contadores de no leídos ya cambiaron.
    if (mounted) unawaited(_refresh());
  }

  Future<void> _join(SocialGroup group) async {
    if (_joining.contains(group.id)) return;
    final l10n = AppLocalizations.of(context)!;
    if (group.needsCode) {
      final joined = await showDialog<bool>(
        context: context,
        builder: (_) => _GroupCodeDialog(group: group),
      );
      if (joined != true || !mounted) return;
    } else {
      setState(() => _joining.add(group.id));
      try {
        await ref.read(socialGroupsProvider.notifier).join(group.id);
      } catch (e) {
        if (mounted) showSocialSnack(context, socialErrorMessage(context, e));
        return;
      } finally {
        if (mounted) setState(() => _joining.remove(group.id));
      }
      if (!mounted) return;
    }
    showSocialSnack(context, l10n.socialLiveGroupJoined);
    await _open(group.copyWith(joined: true));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ref.listen(appResumeCountProvider, (_, _) => unawaited(_refresh()));
    final groups = ref.watch(socialGroupsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.socialGroupsTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: groups.when(
            skipLoadingOnRefresh: true,
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _Centered(
              children: [
                Text(l10n.socialLoadError, textAlign: TextAlign.center),
                const SizedBox(height: padding8),
                Text(
                  socialErrorMessage(context, error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: padding12),
                FilledButton.tonal(
                  key: const ValueKey('social_groups_retry'),
                  onPressed: () => ref.invalidate(socialGroupsProvider),
                  child: Text(l10n.socialTryAgain),
                ),
              ],
            ),
            data: (list) => list.isEmpty
                ? _Centered(
                    children: [
                      Text(
                        l10n.socialLiveGroupsEmpty,
                        key: const ValueKey('social_groups_empty'),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : _list(context, list),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<SocialGroup> groups) {
    final l10n = AppLocalizations.of(context)!;
    final mine = groups.where((g) => g.joined).toList();
    final others = groups.where((g) => !g.joined).toList();
    return ListView(
      key: const ValueKey('social_groups_list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: padding8),
      children: [
        if (mine.isNotEmpty) _SectionTitle(l10n.socialLiveGroupMine),
        for (final group in mine)
          _GroupTile(
            group: group,
            joining: false,
            onOpen: () => _open(group),
            onJoin: null,
          ),
        if (others.isNotEmpty) _SectionTitle(l10n.socialLiveGroupOthers),
        for (final group in others)
          _GroupTile(
            group: group,
            joining: _joining.contains(group.id),
            onOpen: null,
            onJoin: () => _join(group),
          ),
      ],
    );
  }
}

/// Contenido centrado que aun así deja jalar para refrescar.
class _Centered extends StatelessWidget {
  const _Centered({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(padding24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(padding16, padding12, padding16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurface.withOpacityValue(0.65),
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.joining,
    required this.onOpen,
    required this.onJoin,
  });

  final SocialGroup group;
  final bool joining;
  final VoidCallback? onOpen;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.65);
    final kind = switch (group.kind) {
      SocialGroupKind.sangha =>
        group.sanghaName ?? l10n.socialLiveGroupKindSangha,
      SocialGroupKind.course => l10n.socialLiveGroupKindCourse,
      SocialGroupKind.general => null,
    };
    final facts = [
      ?kind,
      l10n.socialLiveGroupMembers(group.memberCount),
      if (!group.joined && group.needsCode) l10n.socialLiveGroupNeedsCode,
    ].join(' · ');
    final description = group.description;
    return Card(
      key: ValueKey('social_group_${group.id}'),
      margin: const EdgeInsets.symmetric(horizontal: padding16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onOpen,
        leading: Icon(
          group.joined ? Icons.forum_outlined : Icons.group_add_outlined,
          color: context.brandAccent,
        ),
        title: Text(group.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              facts,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            if (description != null)
              Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: group.joined
            ? _UnreadBadge(groupId: group.id, count: group.unreadCount)
            : FilledButton.tonal(
                key: ValueKey('social_group_join_${group.id}'),
                onPressed: joining ? null : onJoin,
                child: joining
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.socialLiveGroupJoin),
              ),
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.groupId, required this.count});

  final String groupId;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const Icon(Icons.chevron_right);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Semantics(
      label: l10n.socialLiveGroupUnread(count),
      excludeSemantics: true,
      child: Container(
        key: ValueKey('social_group_unread_$groupId'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: context.brandAccent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.surface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Pide el código de un grupo y hace el intento ahí mismo, para mostrar el
/// error («código incorrecto») sin cerrar el diálogo.
class _GroupCodeDialog extends ConsumerStatefulWidget {
  const _GroupCodeDialog({required this.group});

  final SocialGroup group;

  @override
  ConsumerState<_GroupCodeDialog> createState() => _GroupCodeDialogState();
}

class _GroupCodeDialogState extends ConsumerState<_GroupCodeDialog> {
  final _code = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    if (code.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(socialGroupsProvider.notifier)
          .join(widget.group.id, code: code);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = socialErrorMessage(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.socialLiveGroupCodeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.socialLiveGroupCodeBody),
          const SizedBox(height: padding12),
          TextField(
            key: const ValueKey('social_group_code'),
            controller: _code,
            autofocus: true,
            readOnly: _sending,
            maxLength: 40,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: l10n.socialLiveGroupCodeHint,
              errorText: _error,
              errorMaxLines: 3,
              counterText: '',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.socialCancel),
        ),
        FilledButton(
          key: const ValueKey('social_group_code_submit'),
          onPressed: _code.text.trim().isEmpty || _sending ? null : _submit,
          child: Text(l10n.socialLiveGroupJoin),
        ),
      ],
    );
  }
}
