// Lectura tolerante de JSON para las secciones de comunidad: un campo con un
// tipo inesperado se trata como ausente en lugar de romper toda la pantalla.

String? jsonString(Object? value) {
  if (value is! String) return null;
  return value;
}

/// Texto con contenido real; `null` si falta o solo trae espacios.
String? jsonNonEmptyString(Object? value) {
  final text = jsonString(value);
  if (text == null || text.trim().isEmpty) return null;
  return text;
}

bool jsonBool(Object? value) => value == true;

DateTime? jsonDate(Object? value) {
  final text = jsonString(value);
  if (text == null) return null;
  return DateTime.tryParse(text);
}

/// Los elementos de una lista JSON que son objetos; vacío si no es lista.
List<Map<String, dynamic>> jsonObjectList(Object? value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}
