import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_name.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/views/account/paused_membership_screen.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/views/social/widgets/social_item_actions.dart';
import 'package:medito/views/social/widgets/social_messages.dart';

/// Puerta de las secciones con texto de los miembros (muro, grupos,
/// preguntas, intenciones): pide registrarse una vez con nombre y normas.
/// «Meditar juntos» no pasa por aquí porque solo muestra un conteo.
class SocialGate extends ConsumerWidget {
  const SocialGate({super.key, required this.title, required this.builder});

  /// Título de la sección mientras se pide el nombre.
  final String title;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final sanghaAccess = ref.watch(sanghaAccessProvider);
    if (sanghaAccess?.isPaused == true) {
      return PausedMembershipScreen(
        title: title,
        pausedSanghas: sanghaAccess!.pausedSanghas,
      );
    }
    final profile = ref.watch(socialProfileProvider);
    Widget page(Widget body) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AdaptivePageBody(maxWidth: 760, child: body),
    );
    return profile.when(
      data: (me) {
        if (me.isBanned) {
          return page(
            Padding(
              key: const ValueKey('social_banned'),
              padding: const EdgeInsets.all(padding24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.socialBannedTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: padding8),
                  Text(l10n.socialBannedBody, textAlign: TextAlign.center),
                  // La expulsión se conserva, pero se puede borrar lo propio
                  // y salir (CM-06, CM-71). No abre nada de la comunidad.
                  if (me.registered) ...[
                    const SizedBox(height: padding16),
                    TextButton.icon(
                      key: const ValueKey('social_leave'),
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => leaveSocialCommunity(context, ref),
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.socialLeave),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        if (!me.registered) {
          return SocialNameSetupView(title: title, profile: me);
        }
        final content = builder(context);
        if (sanghaAccess != null &&
            sanghaAccess.status == 'partial_paused' &&
            sanghaAccess.pausedSanghas.isNotEmpty) {
          final paused = sanghaAccess.pausedSanghas.first;
          final contact = [
            if (paused.contactName != null && paused.contactName!.isNotEmpty)
              paused.contactName!,
            if (paused.contactEmail != null && paused.contactEmail!.isNotEmpty)
              paused.contactEmail!,
            if (paused.contactPhone != null && paused.contactPhone!.isNotEmpty)
              paused.contactPhone!,
          ].join(' · ');
          return Column(
            children: [
              Material(
                key: const ValueKey('social_partial_paused_banner'),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: padding16,
                      vertical: padding12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${paused.name}: ${l10n.pausedMembershipBody}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (contact.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            contact,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: content),
            ],
          );
        }
        return content;
      },
      error: (error, _) {
        if (error is ApiRejectedError && error.code == 'membership_paused') {
          return PausedMembershipScreen(
            title: title,
            pausedSanghas: sanghaAccess?.pausedSanghas ?? const [],
          );
        }
        return page(
          Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    socialErrorMessage(context, error),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    key: const ValueKey('social_gate_retry'),
                    onPressed: () => ref.invalidate(socialProfileProvider),
                    child: Text(l10n.socialTryAgain),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => page(const Center(child: CircularProgressIndicator())),
    );
  }
}

/// Registro (nombre, código de entrada si hace falta y normas) o cambio de
/// nombre. Con [rename] la pantalla se cierra al guardar.
class SocialNameSetupView extends ConsumerStatefulWidget {
  const SocialNameSetupView({
    super.key,
    required this.title,
    required this.profile,
    this.rename = false,
  });

  final String title;
  final SocialProfile profile;
  final bool rename;

  @override
  ConsumerState<SocialNameSetupView> createState() =>
      _SocialNameSetupViewState();
}

class _SocialNameSetupViewState extends ConsumerState<SocialNameSetupView> {
  late final _name = TextEditingController(
    text: widget.rename ? widget.profile.name ?? '' : '',
  );
  final _code = TextEditingController();
  bool _acceptRules = false;
  bool _saving = false;
  bool _membershipPaused = false;
  String? _nameError;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _needsCode =>
      !widget.rename &&
      widget.profile.entryCodeRequired &&
      !widget.profile.registered;

  /// Por qué no se puede cambiar el nombre todavía; `null` = sí se puede.
  String? _renameBlocked(BuildContext context) {
    if (!widget.rename) return null;
    final l10n = AppLocalizations.of(context)!;
    if (widget.profile.nameLocked) return l10n.socialErrorNameLocked;
    final from = widget.profile.canChangeNameAt;
    final now = ref.read(socialClockProvider)();
    if (from != null && from.isAfter(now)) {
      return l10n.socialCanChangeNameOn(socialDate(context, from));
    }
    return null;
  }

  Future<void> _submit() async {
    final problem = checkSocialName(_name.text);
    setState(() {
      _nameError = problem == null
          ? null
          : socialNameProblemMessage(context, problem);
      _error = null;
    });
    if (problem != null) return;
    if (!widget.rename && !_acceptRules) {
      setState(
        () => _error = AppLocalizations.of(context)!.socialErrorRulesRequired,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final code = _code.text.trim().toUpperCase();
      final applied = await ref
          .read(socialProfileProvider.notifier)
          .register(
            name: normalizeSocialName(_name.text),
            acceptRules: true,
            entryCode: _needsCode && code.isNotEmpty ? code : null,
          );
      if (!mounted) return;
      if (applied && widget.rename) {
        Navigator.of(context).pop();
        return;
      }
      // Si la respuesta se descartó (otra cuenta, se borró lo social) o la
      // pantalla sigue a la vista, el formulario vuelve a quedar listo
      // (CM-67).
      setState(() => _saving = false);
    } catch (e) {
      if (!mounted) return;
      if (e is ApiRejectedError && e.code == 'membership_paused') {
        ref.invalidate(meProvider);
        setState(() {
          _saving = false;
          _membershipPaused = true;
        });
        return;
      }
      setState(() {
        _saving = false;
        _error = socialErrorMessage(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_membershipPaused) {
      final sanghaAccess = ref.watch(sanghaAccessProvider);
      return PausedMembershipScreen(
        title: widget.title,
        pausedSanghas: sanghaAccess?.pausedSanghas ?? const [],
      );
    }
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final blocked = _renameBlocked(context);
    final rules = widget.profile.rulesText.trim();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: AdaptivePageBody(
        maxWidth: 640,
        child: ListView(
          key: const ValueKey('social_name_setup'),
          padding: const EdgeInsets.all(padding16),
          children: [
            if (!widget.rename) ...[
              Text(
                l10n.socialNameSetupTitle,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: padding8),
              Text(l10n.socialNameSetupIntro),
              const SizedBox(height: padding16),
            ],
            TextField(
              key: const ValueKey('social_name_field'),
              controller: _name,
              enabled: blocked == null && !_saving,
              maxLength: kSocialNameMax,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(
                labelText: l10n.socialNameLabel,
                border: const OutlineInputBorder(),
                errorText: _nameError,
              ),
            ),
            Text(
              l10n.socialNameNotice,
              key: const ValueKey('social_name_notice'),
              style: theme.textTheme.bodySmall,
            ),
            if (widget.rename) ...[
              const SizedBox(height: padding8),
              Text(blocked ?? l10n.socialRenameNotice),
            ],
            if (_needsCode) ...[
              const SizedBox(height: padding16),
              TextField(
                key: const ValueKey('social_entry_code_field'),
                controller: _code,
                enabled: !_saving,
                maxLength: 12,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: l10n.socialEntryCodeLabel,
                  helperText: l10n.socialEntryCodeHint,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            if (!widget.rename) ...[
              const SizedBox(height: padding16),
              Text(l10n.socialRulesTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: padding8),
              if (rules.isNotEmpty)
                Container(
                  key: const ValueKey('social_rules_text'),
                  constraints: const BoxConstraints(maxHeight: 240),
                  padding: const EdgeInsets.all(padding12),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.dividerColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SingleChildScrollView(child: Text(rules)),
                ),
              Text(
                l10n.socialChatsVisibleNotice,
                style: theme.textTheme.bodySmall,
              ),
              CheckboxListTile(
                key: const ValueKey('social_accept_rules'),
                value: _acceptRules,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _acceptRules = value ?? false),
                title: Text(l10n.socialAcceptRules),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: padding8),
                child: Text(
                  _error!,
                  key: const ValueKey('social_name_error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: padding8),
            FilledButton(
              key: const ValueKey('social_name_submit'),
              onPressed: _saving || blocked != null ? null : _submit,
              child: Text(
                widget.rename ? l10n.socialRenameSave : l10n.socialRegister,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
