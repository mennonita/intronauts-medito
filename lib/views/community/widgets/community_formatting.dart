import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medito/models/community/teaching_event.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// «lunes, 8 de diciembre de 2026» en el idioma de la app.
String formatLongDate(BuildContext context, DateTime date) =>
    DateFormat.yMMMMEEEEd(_locale(context)).format(date);

/// «8 dic 2026».
String formatShortDate(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(_locale(context)).format(date);

/// Horario del evento en la zona del dispositivo: «19:00 – 20:30», o con
/// fechas si termina otro día.
String formatEventTime(BuildContext context, TeachingEvent event) {
  final locale = _locale(context);
  final time = DateFormat.jm(locale);
  final start = event.startsAt;
  final end = event.endsAt;
  final sameDay =
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;
  if (sameDay) return '${time.format(start)} – ${time.format(end)}';
  final dayTime = DateFormat.MMMd(locale).add_jm();
  return '${dayTime.format(start)} – ${dayTime.format(end)}';
}
