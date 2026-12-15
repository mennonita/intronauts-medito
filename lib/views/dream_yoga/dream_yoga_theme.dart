import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';

/// Paleta ultra-oscura sin luz azul ni blanco puro para despertar y ritual nocturno.
abstract final class DreamYogaColors {
  static const Color background = Color(0xFF080606);
  static const Color surface = Color(0xFF140F0E);
  static const Color elevated = Color(0xFF1F1614);
  static const Color textPrimary = Color(0xFFE8C9A0);
  static const Color textSecondary = Color(0xFFA98B6B);
  static const Color accent = Color(0xFFC95B48);
  static const Color border = Color(0xFF2D201D);
  static const Color warmAmber = Color(0xFFD49A6A);
}

/// Tema ultra-oscuro sin luz azul ni blanco puro (`#FFFFFF`) para proteger el
/// descanso al despertar y durante el ritual nocturno.
ThemeData dreamYogaUltraDarkTheme(BuildContext context) {
  final base = ThemeData.dark(useMaterial3: true);
  final colorScheme = const ColorScheme.dark(
    primary: DreamYogaColors.accent,
    onPrimary: DreamYogaColors.background,
    primaryContainer: DreamYogaColors.elevated,
    onPrimaryContainer: DreamYogaColors.textPrimary,
    secondary: DreamYogaColors.warmAmber,
    onSecondary: DreamYogaColors.background,
    secondaryContainer: DreamYogaColors.elevated,
    onSecondaryContainer: DreamYogaColors.textPrimary,
    surface: DreamYogaColors.surface,
    onSurface: DreamYogaColors.textPrimary,
    onSurfaceVariant: DreamYogaColors.textSecondary,
    surfaceContainerLowest: DreamYogaColors.background,
    surfaceContainerLow: DreamYogaColors.surface,
    surfaceContainer: DreamYogaColors.surface,
    surfaceContainerHigh: DreamYogaColors.elevated,
    surfaceContainerHighest: DreamYogaColors.elevated,
    outline: DreamYogaColors.border,
    outlineVariant: DreamYogaColors.border,
    error: DreamYogaColors.accent,
    onError: DreamYogaColors.background,
  );

  final textTheme = base.textTheme.apply(
    bodyColor: DreamYogaColors.textPrimary,
    displayColor: DreamYogaColors.textPrimary,
  );

  return base.copyWith(
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: DreamYogaColors.background,
    canvasColor: DreamYogaColors.background,
    cardColor: DreamYogaColors.surface,
    dividerColor: DreamYogaColors.border,
    textTheme: textTheme,
    iconTheme: const IconThemeData(color: DreamYogaColors.textPrimary),
    appBarTheme: const AppBarTheme(
      backgroundColor: DreamYogaColors.background,
      foregroundColor: DreamYogaColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: DreamYogaColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: DreamYogaColors.border),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: DreamYogaColors.background,
      modalBackgroundColor: DreamYogaColors.background,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: DreamYogaColors.textSecondary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: DreamYogaColors.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: DreamYogaColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: DreamYogaColors.textSecondary,
        height: 1.45,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: DreamYogaColors.border),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: DreamYogaColors.elevated,
      selectedColor: DreamYogaColors.accent.withValues(alpha: 0.28),
      disabledColor: DreamYogaColors.surface,
      labelStyle: const TextStyle(color: DreamYogaColors.textPrimary),
      secondaryLabelStyle: const TextStyle(color: DreamYogaColors.textPrimary),
      checkmarkColor: DreamYogaColors.textPrimary,
      side: const BorderSide(color: DreamYogaColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DreamYogaColors.surface,
      hintStyle: const TextStyle(color: DreamYogaColors.textSecondary),
      labelStyle: const TextStyle(color: DreamYogaColors.textSecondary),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DreamYogaColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DreamYogaColors.accent, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DreamYogaColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: DreamYogaColors.accent,
        foregroundColor: DreamYogaColors.background,
        disabledBackgroundColor: DreamYogaColors.elevated,
        disabledForegroundColor: DreamYogaColors.textSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: DreamYogaColors.accent,
        foregroundColor: DreamYogaColors.background,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: DreamYogaColors.textPrimary,
        side: const BorderSide(color: DreamYogaColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: DreamYogaColors.warmAmber,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return DreamYogaColors.textPrimary;
        }
        return DreamYogaColors.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return DreamYogaColors.accent;
        }
        return DreamYogaColors.elevated;
      }),
      trackOutlineColor: WidgetStateProperty.all(DreamYogaColors.border),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return DreamYogaColors.accent;
        }
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(DreamYogaColors.background),
      side: const BorderSide(color: DreamYogaColors.textSecondary, width: 1.5),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: DreamYogaColors.accent,
      inactiveTrackColor: DreamYogaColors.elevated,
      thumbColor: DreamYogaColors.textPrimary,
      overlayColor: Color(0x33C95B48),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: DreamYogaColors.elevated,
      contentTextStyle: const TextStyle(color: DreamYogaColors.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: DreamYogaColors.border),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: DreamYogaColors.accent,
      linearTrackColor: DreamYogaColors.elevated,
    ),
  );
}

/// Formatea una fecha local como `YYYY-MM-DD` para endpoints diarios.
String dreamYogaFormatLocalDate(DateTime dateTime) {
  final local = dateTime.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String dreamRecallLabel(AppLocalizations l10n, DreamRecallLevel level) {
  switch (level) {
    case DreamRecallLevel.none:
      return l10n.dreamYogaRecallNone;
    case DreamRecallLevel.fragment:
      return l10n.dreamYogaRecallFragment;
    case DreamRecallLevel.partial:
      return l10n.dreamYogaRecallPartial;
    case DreamRecallLevel.vivid:
      return l10n.dreamYogaRecallVivid;
  }
}

String dreamLucidityLabel(AppLocalizations l10n, DreamLucidityLevel level) {
  switch (level) {
    case DreamLucidityLevel.nonLucid:
      return l10n.dreamYogaLucidityNonLucid;
    case DreamLucidityLevel.preLucid:
      return l10n.dreamYogaLucidityPreLucid;
    case DreamLucidityLevel.lucid:
      return l10n.dreamYogaLucidityLucid;
    case DreamLucidityLevel.clearLight:
      return l10n.dreamYogaLucidityClearLight;
  }
}

String dreamSignCategoryLabel(
  AppLocalizations l10n,
  DreamSignCategory category,
) {
  switch (category) {
    case DreamSignCategory.innerAwareness:
      return l10n.dreamYogaSignCatInnerAwareness;
    case DreamSignCategory.action:
      return l10n.dreamYogaSignCatAction;
    case DreamSignCategory.form:
      return l10n.dreamYogaSignCatForm;
    case DreamSignCategory.context:
      return l10n.dreamYogaSignCatContext;
  }
}

String dreamPracticeStageLabel(
  AppLocalizations l10n,
  DreamPracticeStage stage,
) {
  switch (stage) {
    case DreamPracticeStage.recall:
      return l10n.dreamYogaStageRecall;
    case DreamPracticeStage.recognition:
      return l10n.dreamYogaStageRecognition;
    case DreamPracticeStage.stabilization:
      return l10n.dreamYogaStageStabilization;
    case DreamPracticeStage.transformation:
      return l10n.dreamYogaStageTransformation;
    case DreamPracticeStage.illusoryEmptiness:
      return l10n.dreamYogaStageIllusoryEmptiness;
    case DreamPracticeStage.clearLightSleep:
      return l10n.dreamYogaStageClearLightSleep;
  }
}

String dreamCaptureModeLabel(AppLocalizations l10n, DreamCaptureMode mode) {
  switch (mode) {
    case DreamCaptureMode.text:
      return l10n.dreamYogaCaptureModeText;
    case DreamCaptureMode.voiceDictation:
      return l10n.dreamYogaCaptureModeDictation;
    case DreamCaptureMode.audioLocal:
      return l10n.dreamYogaCaptureModeAudioLocal;
  }
}

String dreamProspectiveStatusLabel(
  AppLocalizations l10n,
  DreamProspectiveTargetStatus status,
) {
  switch (status) {
    case DreamProspectiveTargetStatus.pending:
      return l10n.dreamYogaTargetPending;
    case DreamProspectiveTargetStatus.hit:
      return l10n.dreamYogaTargetHit;
    case DreamProspectiveTargetStatus.missed:
      return l10n.dreamYogaTargetMissed;
  }
}

/// Diálogo obligatorio de consentimiento y cuidado del sueño antes de activar WBTB.
Future<bool> showDreamYogaWbtbConsentDialog(
  BuildContext context, {
  required String safetyNotice,
  bool ultraDark = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      final dialog = AlertDialog(
        key: const ValueKey('dream_wbtb_consent_dialog'),
        title: Text(l10n.dreamYogaWbtbConsentTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (safetyNotice.trim().isNotEmpty) ...[
                Text(safetyNotice.trim()),
                const SizedBox(height: 12),
              ],
              Text(l10n.dreamYogaWbtbConsentDisclosure),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('dream_wbtb_consent_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('dream_wbtb_consent_accept'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.dreamYogaWbtbConsentAccept),
          ),
        ],
      );
      if (ultraDark) {
        return Theme(data: dreamYogaUltraDarkTheme(dialogContext), child: dialog);
      }
      return dialog;
    },
  );
  return result == true;
}
