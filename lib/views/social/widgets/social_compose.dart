import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_pending_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:uuid/uuid.dart';

/// Arma lo que se envía con la llave de esta redacción.
typedef SocialItemBuilder =
    SocialPendingItem Function(
      String clientKey,
      String body,
      DateTime firstAttemptAt,
    );

/// Muestra el resultado de un envío que cerró la redacción.
void reportSocialSend(
  BuildContext context,
  SocialSendResult result,
  SocialPendingKind kind,
) {
  final l10n = AppLocalizations.of(context)!;
  switch (result.status) {
    case SocialSendStatus.pending:
      showSocialSnack(context, l10n.socialSentPending);
    case SocialSendStatus.replayDeleted:
      showSocialSnack(context, l10n.socialReplayDeleted);
    case SocialSendStatus.expired:
      showSocialSnack(context, l10n.socialPendingExpired);
    case SocialSendStatus.rejected:
      showSocialSnack(
        context,
        socialSendErrorMessage(context, kind, result.error!),
      );
    case SocialSendStatus.sent:
    case SocialSendStatus.discarded:
      break;
  }
}

/// Aviso de silencio por moderación; nada si la persona puede escribir.
class SocialMutedBanner extends ConsumerWidget {
  const SocialMutedBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(socialProfileProvider).value;
    final sanction = profile?.sanction;
    if (sanction == null ||
        !profile!.isMutedAt(ref.read(socialClockProvider)())) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final until = sanction.until;
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('social_muted_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(padding12),
      margin: const EdgeInsets.only(bottom: padding8),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withOpacityValue(0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        until == null
            ? l10n.socialMutedBannerNoDate
            : l10n.socialMutedBanner(socialDate(context, until)),
      ),
    );
  }
}

/// Redacción en una hoja inferior: texto con contador y opciones extra. La
/// llave (`clientKey`) se crea una vez por redacción y se reutiliza en cada
/// intento; si no hay respuesta clara el texto queda pendiente.
class SocialComposeSheet extends ConsumerStatefulWidget {
  const SocialComposeSheet({
    super.key,
    required this.title,
    required this.hint,
    required this.submitLabel,
    required this.maxLength,
    required this.buildItem,
    this.minLength = 1,
    this.minLengthMessage,
    this.extra,
  });

  final String title;
  final String hint;
  final String submitLabel;
  final int maxLength;
  final int minLength;
  final String? minLengthMessage;
  final SocialItemBuilder buildItem;

  /// Opciones propias (tipo de intención, modo de la pregunta…).
  final Widget? extra;

  @override
  ConsumerState<SocialComposeSheet> createState() => _SocialComposeSheetState();
}

class _SocialComposeSheetState extends ConsumerState<SocialComposeSheet> {
  var _clientKey = const Uuid().v4();
  final _text = TextEditingController();
  DateTime? _firstAttemptAt;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String get _body => _text.text.trim();

  bool get _valid =>
      _body.runes.length >= widget.minLength &&
      _body.runes.length <= widget.maxLength;

  Future<void> _submit() async {
    if (!_valid || _sending) return;
    final firstAttemptAt = _firstAttemptAt ??= ref.read(socialClockProvider)();
    final item = widget.buildItem(_clientKey, _body, firstAttemptAt);
    // Mientras se envía, el texto y las opciones no cambian: lo que se ve es
    // lo que se mandó (CM-69).
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await ref.read(socialActionsProvider).send(item);
    if (!mounted) return;
    // Un rechazo es definitivo: el texto se queda para corregirlo y el
    // siguiente intento es un envío nuevo, con otra llave. Si el plazo de la
    // llave venció, el texto tampoco se pierde (CM-81).
    if (result.status == SocialSendStatus.rejected ||
        result.status == SocialSendStatus.expired) {
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _sending = false;
        _clientKey = const Uuid().v4();
        _firstAttemptAt = null;
        _error = result.status == SocialSendStatus.expired
            ? l10n.socialPendingExpired
            : socialSendErrorMessage(context, item.kind, result.error!);
      });
      return;
    }
    // El aviso se muestra en la pantalla de abajo, no en la hoja.
    final l10n = AppLocalizations.of(context)!;
    final message = switch (result.status) {
      SocialSendStatus.pending => l10n.socialSentPending,
      SocialSendStatus.replayDeleted => l10n.socialReplayDeleted,
      _ => null,
    };
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop();
    if (message != null) {
      messenger?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final length = _body.runes.length;
    final tooShort = length > 0 && length < widget.minLength;
    final profile = ref.watch(socialProfileProvider).value;
    final muted = profile?.isMutedAt(ref.read(socialClockProvider)()) ?? false;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(padding16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: padding12),
              const SocialMutedBanner(),
              TextField(
                key: const ValueKey('social_compose_text'),
                controller: _text,
                autofocus: true,
                readOnly: _sending,
                minLines: 3,
                maxLines: 8,
                maxLength: widget.maxLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  border: const OutlineInputBorder(),
                  errorText: tooShort ? widget.minLengthMessage : null,
                ),
              ),
              if (widget.extra != null)
                AbsorbPointer(
                  key: const ValueKey('social_compose_options'),
                  absorbing: _sending,
                  child: Opacity(
                    opacity: _sending ? 0.5 : 1,
                    child: widget.extra,
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: padding8),
                  child: Text(
                    _error!,
                    key: const ValueKey('social_compose_error'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: padding8),
              FilledButton(
                key: const ValueKey('social_compose_submit'),
                onPressed: _valid && !_sending && !muted ? _submit : null,
                child: _sending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.submitLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showSocialComposeSheet(BuildContext context, Widget sheet) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => sheet,
  );
}

/// Envíos pendientes de un tipo (y de una publicación, para comentarios),
/// con «Reintentar» y «Descartar». Pasadas 24 horas desde el primer intento
/// ya no se reintenta: se ofrece «Copiar texto» y «Descartar» (CM-45).
class SocialPendingList extends ConsumerWidget {
  const SocialPendingList({super.key, required this.kind, this.parentId});

  final SocialPendingKind kind;
  final String? parentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref
        .watch(socialPendingProvider)
        .where((i) => i.kind == kind && i.parentId == parentId)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [for (final item in items) _PendingCard(item: item)],
    );
  }
}

class _PendingCard extends ConsumerStatefulWidget {
  const _PendingCard({required this.item});

  final SocialPendingItem item;

  @override
  ConsumerState<_PendingCard> createState() => _PendingCardState();
}

class _PendingCardState extends ConsumerState<_PendingCard> {
  bool _sending = false;

  Future<void> _retry() async {
    setState(() => _sending = true);
    final result = await ref.read(socialActionsProvider).send(widget.item);
    if (!mounted) return;
    setState(() => _sending = false);
    reportSocialSend(context, result, widget.item.kind);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final item = widget.item;
    // La hora se toma en cada dibujo: un reintento vencido cambia los botones.
    final now = ref.read(socialClockProvider)();
    final canRetry = item.canRetryAt(now);
    final actions = ref.read(socialActionsProvider);
    return Card(
      key: ValueKey('social_pending_${item.clientKey}'),
      margin: const EdgeInsets.symmetric(
        horizontal: padding16,
        vertical: padding8,
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.body, maxLines: 4, overflow: TextOverflow.ellipsis),
            const SizedBox(height: padding8),
            Text(
              socialPendingMessage(context, item, now),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            Wrap(
              spacing: padding8,
              children: [
                if (canRetry)
                  TextButton(
                    key: const ValueKey('social_pending_retry'),
                    onPressed: _sending ? null : _retry,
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
                  onPressed: _sending
                      ? null
                      : () => actions.discardPending(item.clientKey),
                  child: Text(l10n.socialDiscard),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
