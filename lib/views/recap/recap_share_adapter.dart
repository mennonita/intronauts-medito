import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/services/recap/recap_calculator.dart';
import 'package:medito/views/share/share_card_preview_sheet.dart';

Future<void> showRecapSharePreview(
  BuildContext context,
  YearlyRecap recap, {
  required bool Function() isCurrentAccount,
  required ValueListenable<bool> accountActive,
}) => ShareCardPreviewSheet.show(
  context,
  data: recapShareCardData(recap),
  isCurrentAccount: isCurrentAccount,
  accountActive: accountActive,
);

RecapCard recapShareCardData(YearlyRecap recap) => RecapCard(
  year: recap.year,
  minutes: recap.minutes,
  minutesQuality: switch (recap.minutesQuality) {
    RecapMinutesQuality.exact => MinutesQuality.exact,
    RecapMinutesQuality.approx => MinutesQuality.approx,
    RecapMinutesQuality.unknown => MinutesQuality.unknown,
  },
  sessions: recap.sessions,
  longestStreak: recap.longestStreak,
  topTrackTitle: recap.topTrackTitle,
  activeDays: recap.activeDays,
);
