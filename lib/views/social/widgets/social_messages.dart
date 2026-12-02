import 'package:flutter/material.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/social_error_code.dart';
import 'package:medito/models/social/social_name.dart';
import 'package:medito/models/social/social_pending_item.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';

/// El mensaje para una persona de un error de la comunidad: cada código de
/// rechazo tiene el suyo; lo demás usa el texto general de errores.
String socialErrorMessage(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context)!;
  if (error is! ApiRejectedError) return l10n.socialErrorGeneric;
  return switch (error.code) {
    SocialErrorCode.muted => l10n.socialErrorMuted,
    SocialErrorCode.banned => l10n.socialErrorBanned,
    SocialErrorCode.notGroupMember => l10n.socialErrorNotGroupMember,
    SocialErrorCode.notAllowed => l10n.socialErrorNotAllowed,
    SocialErrorCode.ownContent => l10n.socialErrorOwnContent,
    SocialErrorCode.notFound => l10n.socialErrorNotFound,
    SocialErrorCode.nameRequired => l10n.socialErrorNameRequired,
    SocialErrorCode.rulesRequired => l10n.socialErrorRulesRequired,
    SocialErrorCode.nameLocked => l10n.socialErrorNameLocked,
    SocialErrorCode.nameChangeTooSoon => l10n.socialErrorNameChangeTooSoon,
    SocialErrorCode.closed => l10n.socialErrorClosed,
    SocialErrorCode.nameInvalid => l10n.socialErrorNameInvalid,
    SocialErrorCode.nameNotAllowed => l10n.socialErrorNameNotAllowed,
    SocialErrorCode.invalidCode => l10n.socialErrorInvalidCode,
    SocialErrorCode.blockedWord => l10n.socialErrorBlockedWord,
    SocialErrorCode.rateLimited =>
      error.retryAfterSeconds != null && error.retryAfterSeconds! > 0
          ? l10n.socialErrorRateLimitedMinutes(
              (error.retryAfterSeconds! / 60).ceil(),
            )
          : l10n.socialErrorRateLimited,
    _ => l10n.socialErrorGeneric,
  };
}

/// El mensaje de un envío rechazado. Un comentario cuya publicación ya no
/// existe dice «Esta publicación ya no está disponible» (CM-70).
String socialSendErrorMessage(
  BuildContext context,
  SocialPendingKind kind,
  Object error,
) {
  if (kind == SocialPendingKind.comment &&
      error is ApiRejectedError &&
      error.code == SocialErrorCode.notFound) {
    return AppLocalizations.of(context)!.socialErrorPostGone;
  }
  return socialErrorMessage(context, error);
}

/// Mensaje para un nombre que no pasa la revisión local.
String socialNameProblemMessage(BuildContext context, SocialNameProblem p) {
  final l10n = AppLocalizations.of(context)!;
  return switch (p) {
    SocialNameProblem.length => l10n.socialNameProblemLength,
    SocialNameProblem.characters => l10n.socialNameProblemCharacters,
    SocialNameProblem.words => l10n.socialNameProblemWords,
  };
}

void showSocialSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(SnackBar(content: Text(message)));
}

/// Fecha corta para notas de moderación y del nombre.
String socialDate(BuildContext context, DateTime date) =>
    formatShortDate(context, date);

/// Texto que acompaña un envío pendiente.
String socialPendingMessage(
  BuildContext context,
  SocialPendingItem item,
  DateTime now,
) {
  final l10n = AppLocalizations.of(context)!;
  return item.canRetryAt(now)
      ? l10n.socialPendingNotSent
      : l10n.socialPendingExpired;
}
