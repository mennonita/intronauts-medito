import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/chat_log.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/live/chat_sync_controller.dart';
import 'package:medito/providers/social/live/social_groups_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/social/widgets/social_compose.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Chat de un grupo. El texto de los miembros es plano: sin Markdown ni
/// enlaces que se puedan tocar.
class SocialChatView extends ConsumerStatefulWidget {
  const SocialChatView({super.key, required this.group});

  final SocialGroup group;

  @override
  ConsumerState<SocialChatView> createState() => _SocialChatViewState();
}

class _SocialChatViewState extends ConsumerState<SocialChatView>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _input = TextEditingController();
  late final ChatSyncController _controller;
  bool _foreground = true;
  bool _leaving = false;

  /// Otra pantalla cubre el chat: no se sondea ni se marca leído (CM-2C-12).
  bool _covered = false;

  String get _groupId => widget.group.id;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(chatSyncControllerProvider(_groupId).notifier);
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _scroll.addListener(_onScroll);
    _input.addListener(() => setState(() {}));
    // El estado de un proveedor no se cambia mientras se arma la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncActive());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final covered = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (covered == _covered) return;
    _covered = covered;
    // El estado del proveedor no se cambia mientras se arma la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncActive());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // En pausa: el historial queda en memoria y se pone al día al volver.
    _controller.setActive(false);
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncActive();
  }

  void _syncActive() {
    if (!mounted) return;
    _controller.setActive(_foreground && !_leaving && !_covered);
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    // La lista está invertida: 0 es el último mensaje.
    _controller.setAtBottom(position.pixels <= 48);
    if (position.pixels >= position.maxScrollExtent - 200) {
      scheduleMicrotask(() {
        if (mounted) unawaited(_controller.loadOlder());
      });
    }
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _controller.send(text);
    _input.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// La cuenta cambió o salí de la comunidad: este chat ya no es mío.
  void _closeSelf() {
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    final navigator = Navigator.of(context);
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await confirmSocialDialog(
      context,
      title: l10n.socialLiveGroupLeaveConfirmTitle,
      body: l10n.socialLiveGroupLeaveConfirmBody,
      confirm: l10n.socialLiveGroupLeaveConfirm,
      confirmKey: const ValueKey('social_group_leave_confirm'),
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    _leaving = true;
    _syncActive();
    try {
      await ref.read(socialGroupsProvider.notifier).leave(_groupId);
      if (!mounted) return;
      // El historial de un grupo que dejé no se queda en memoria.
      ref.invalidate(chatSyncControllerProvider(_groupId));
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.socialLiveGroupLeft)),
      );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      _leaving = false;
      _syncActive();
      showSocialSnack(context, socialErrorMessage(context, e));
    }
  }

  Future<void> _showActions(SocialChatMessage message) async {
    final actions = _actionsFor(message);
    if (actions.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    String label(SocialItemAction action) => switch (action) {
      SocialItemAction.report => l10n.socialReport,
      SocialItemAction.block => l10n.socialBlock,
      SocialItemAction.delete => l10n.socialDelete,
    };
    IconData icon(SocialItemAction action) => switch (action) {
      SocialItemAction.report => Icons.flag_outlined,
      SocialItemAction.block => Icons.block,
      SocialItemAction.delete => Icons.delete_outline,
    };
    final chosen = await showModalBottomSheet<SocialItemAction>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in SocialItemAction.values)
              if (actions.contains(action))
                ListTile(
                  key: ValueKey('social_action_${action.name}'),
                  leading: Icon(icon(action)),
                  title: Text(label(action)),
                  onTap: () => Navigator.of(sheetContext).pop(action),
                ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final author = message.author;
    switch (chosen) {
      case SocialItemAction.report:
        await reportSocialItem(
          context,
          target: SocialReportTarget.message,
          id: message.id,
        );
      case SocialItemAction.block:
        if (author != null) await blockSocialAuthor(context, ref, author);
      case SocialItemAction.delete:
        await deleteSocialItem(
          context,
          () => _controller.deleteMessage(message.id),
        );
    }
  }

  /// Sobre un mensaje legible, las acciones de siempre. Uno mío retenido o
  /// retirado por moderación se puede eliminar sin mostrar su texto
  /// (CM-2C-22).
  static Set<SocialItemAction> _actionsFor(SocialChatMessage message) {
    if (message.hasText) {
      return socialItemActions(mine: message.mine, author: message.author);
    }
    if (message.mine &&
        message.author != null &&
        message.status == SocialMessageStatus.removed) {
      return const {SocialItemAction.delete};
    }
    return const {};
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    ref.listen(socialGenerationProvider, (previous, next) {
      if (previous != next && mounted && !_leaving) _closeSelf();
    });
    final chat = ref.watch(chatSyncControllerProvider(_groupId));
    final members = chat.memberCount ?? widget.group.memberCount;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.group.name, overflow: TextOverflow.ellipsis),
            Text(
              l10n.socialLiveGroupMembers(members),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            key: const ValueKey('social_chat_menu'),
            tooltip: l10n.socialMenuTooltip,
            onSelected: (_) => _leave(),
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const ValueKey('social_chat_leave'),
                value: 'leave',
                child: Text(l10n.socialLiveGroupLeave),
              ),
            ],
          ),
        ],
      ),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: Column(
          children: [
            _ModerationNotice(text: l10n.socialChatsVisibleNotice),
            if (chat.reconnecting)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.socialLiveChatReconnecting,
                  key: const ValueKey('social_chat_reconnecting'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            Expanded(child: _body(context, chat)),
            if (chat.stopped)
              _StoppedNotice(code: chat.stopCode!)
            else
              _composer(context),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ChatState chat) {
    final l10n = AppLocalizations.of(context)!;
    if (chat.messages.isEmpty && chat.pending.isEmpty) {
      if (chat.loading) {
        return Center(
          child: chat.loadFailed
              ? Padding(
                  padding: const EdgeInsets.all(padding24),
                  child: Text(
                    l10n.socialLiveChatLoadFailed,
                    key: const ValueKey('social_chat_load_failed'),
                    textAlign: TextAlign.center,
                  ),
                )
              : const CircularProgressIndicator(),
        );
      }
      if (chat.stopped) return const SizedBox.shrink();
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(padding24),
          child: Text(
            l10n.socialLiveChatEmpty,
            key: const ValueKey('social_chat_empty'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final now = ref.read(socialClockProvider)();
    final pending = chat.pending;
    final messages = chat.messages;
    final showTop = chat.hasMoreBefore || chat.loadingOlder;
    final count = pending.length + messages.length + (showTop ? 1 : 0);
    return ListView.builder(
      key: const ValueKey('social_chat_list'),
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: padding12,
        vertical: padding8,
      ),
      itemCount: count,
      itemBuilder: (context, index) {
        // Invertida: primero lo pendiente (abajo), luego del más nuevo al
        // más antiguo y, hasta arriba, «Ver mensajes anteriores».
        if (index < pending.length) {
          final item = pending[pending.length - 1 - index];
          return _PendingBubble(
            key: ValueKey('social_chat_pending_${item.clientKey}'),
            item: item,
            canRetry: item.canRetryAt(now) && !chat.stopped,
            onRetry: () => _controller.retry(item.clientKey),
            onDiscard: () => _controller.discard(item.clientKey),
          );
        }
        final offset = index - pending.length;
        if (offset < messages.length) {
          final message = messages[messages.length - 1 - offset];
          return _MessageBubble(
            key: ValueKey('social_chat_message_${message.id}'),
            message: message,
            now: now,
            onLongPress: _actionsFor(message).isEmpty
                ? null
                : () => _showActions(message),
          );
        }
        return _OlderLoader(
          loading: chat.loadingOlder,
          failed: chat.olderFailed,
          onLoad: () => unawaited(_controller.loadOlder()),
        );
      },
    );
  }

  Widget _composer(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(socialProfileProvider).value;
    final muted = profile?.isMutedAt(ref.read(socialClockProvider)()) ?? false;
    final length = _input.text.runes.length;
    final canSend = !muted && _input.text.trim().isNotEmpty;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(padding12, 4, padding12, padding8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SocialMutedBanner(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('social_chat_input'),
                    controller: _input,
                    enabled: !muted,
                    minLines: 1,
                    maxLines: 5,
                    // El servidor cuenta puntos de código, no caracteres
                    // visibles: un emoji compuesto vale varios.
                    inputFormatters: const [
                      RuneLimitFormatter(kChatMessageMaxLength),
                    ],
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.socialLiveChatHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                      // El contador solo aparece cerca del límite.
                      counterText: length >= kChatMessageMaxLength - 200
                          ? '$length/$kChatMessageMaxLength'
                          : '',
                    ),
                  ),
                ),
                const SizedBox(width: padding8),
                IconButton.filled(
                  key: const ValueKey('social_chat_send'),
                  tooltip: l10n.socialLiveChatSend,
                  onPressed: canSend ? _send : null,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// «El equipo de moderación puede leer los chats de grupo.»
class _ModerationNotice extends StatelessWidget {
  const _ModerationNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);
    return Container(
      key: const ValueKey('social_chat_notice'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: padding16,
        vertical: padding8,
      ),
      color: theme.colorScheme.surfaceContainerHighest.withOpacityValue(0.5),
      child: Row(
        children: [
          Icon(Icons.visibility_outlined, size: 16, color: muted),
          const SizedBox(width: padding8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso cuando el chat ya no se puede seguir (sin acceso, cerrado…).
class _StoppedNotice extends StatelessWidget {
  const _StoppedNotice({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        key: const ValueKey('social_chat_stopped'),
        width: double.infinity,
        margin: const EdgeInsets.all(padding12),
        padding: const EdgeInsets.all(padding12),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer.withOpacityValue(0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          socialErrorMessage(
            context,
            ApiRejectedError(statusCode: 403, code: code),
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _OlderLoader extends StatelessWidget {
  const _OlderLoader({
    required this.loading,
    required this.failed,
    required this.onLoad,
  });

  final bool loading;
  final bool failed;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(padding12),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return Center(
      child: TextButton(
        key: const ValueKey('social_chat_load_older'),
        onPressed: onLoad,
        child: Text(
          failed
              ? l10n.socialLiveChatLoadOlderFailed
              : l10n.socialLiveChatLoadOlder,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

String _messageTime(BuildContext context, DateTime at, DateTime now) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final local = at.toLocal();
  final today = now.toLocal();
  final time = DateFormat.Hm(locale).format(local);
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay ? time : '${DateFormat.MMMd(locale).format(local)}, $time';
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.mine, required this.child, this.faded = false});

  final bool mine;
  final bool faded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = mine
        ? context.brandAccent.withOpacityValue(faded ? 0.1 : 0.18)
        : theme.colorScheme.surfaceContainerHighest;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.now,
    required this.onLongPress,
  });

  final SocialChatMessage message;
  final DateTime now;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.6);
    final author = message.author;
    final placeholder = switch (message.status) {
      SocialMessageStatus.deleted => l10n.socialLiveChatDeleted,
      SocialMessageStatus.removed => l10n.socialLiveChatRemoved,
      SocialMessageStatus.visible =>
        message.blockedByMe ? l10n.socialLiveChatBlocked : null,
    };
    final showAuthor = !message.mine && author != null && placeholder == null;
    final bubble = _Bubble(
      mine: message.mine,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showAuthor)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      author.name,
                      style: theme.textTheme.labelLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (author.verified) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.verified_outlined,
                      size: 14,
                      color: context.brandAccent,
                      semanticLabel: l10n.socialVerifiedBadge,
                    ),
                  ],
                  if (author.staff) ...[
                    const SizedBox(width: 6),
                    SocialStaffBadge(label: l10n.socialStaffBadge),
                  ],
                ],
              ),
            ),
          if (placeholder != null)
            Text(
              placeholder,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: muted,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Text(message.body),
          const SizedBox(height: 2),
          Text(
            _messageTime(context, message.createdAt, now),
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
        ],
      ),
    );
    if (onLongPress == null) return bubble;
    return Semantics(
      onLongPressHint: l10n.socialLiveChatMessageActions,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: onLongPress,
        child: bubble,
      ),
    );
  }
}

/// Un mensaje mío que el servidor aún no confirma. Si falló: «Reintentar»
/// mientras su llave sirva; después, «Copiar texto». Siempre «Descartar».
class _PendingBubble extends StatelessWidget {
  const _PendingBubble({
    super.key,
    required this.item,
    required this.canRetry,
    required this.onRetry,
    required this.onDiscard,
  });

  final ChatPendingMessage item;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.6);
    final sending = item.status == ChatPendingStatus.sending;
    final error = item.error;
    final problem = error != null
        ? socialErrorMessage(context, error)
        : canRetry
        ? l10n.socialPendingNotSent
        : l10n.socialPendingExpired;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _Bubble(
          mine: true,
          faded: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.body),
              if (sending) ...[
                const SizedBox(height: 2),
                Text(
                  l10n.socialLiveChatSending,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ],
            ],
          ),
        ),
        if (!sending) ...[
          Text(
            problem,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          Wrap(
            spacing: padding8,
            alignment: WrapAlignment.end,
            children: [
              if (canRetry)
                TextButton(
                  key: const ValueKey('social_pending_retry'),
                  onPressed: onRetry,
                  child: Text(l10n.socialRetry),
                )
              else
                TextButton(
                  key: const ValueKey('social_pending_copy'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: item.body));
                    if (context.mounted) {
                      showSocialSnack(context, l10n.socialCopied);
                    }
                  },
                  child: Text(l10n.socialCopyText),
                ),
              TextButton(
                key: const ValueKey('social_pending_discard'),
                onPressed: onDiscard,
                child: Text(l10n.socialDiscard),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Corta el texto a [maxRunes] puntos de código, como cuenta el servidor.
class RuneLimitFormatter extends TextInputFormatter {
  const RuneLimitFormatter(this.maxRunes);

  final int maxRunes;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= maxRunes) return newValue;
    // Si ya estaba en el límite, la edición no pasa.
    if (oldValue.text.runes.length >= maxRunes &&
        newValue.text.length > oldValue.text.length) {
      return oldValue;
    }
    final text = String.fromCharCodes(newValue.text.runes.take(maxRunes));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
