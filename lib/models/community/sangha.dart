import 'community_json.dart';

/// Una sangha (grupo local) de la instalación.
class Sangha {
  const Sangha({required this.id, required this.name, this.city});

  final String id;
  final String name;
  final String? city;

  static Sangha? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final name = jsonNonEmptyString(json['name']);
    if (id == null || name == null) return null;
    return Sangha(id: id, name: name, city: jsonNonEmptyString(json['city']));
  }

  static List<Sangha> listFromJson(Object? value) =>
      jsonObjectList(value).map(Sangha.tryParse).whereType<Sangha>().toList();
}

/// La sangha a la que pertenece un evento o comunicado. `null` en el modelo
/// que la contiene significa «General» (para todas las sanghas).
class SanghaRef {
  const SanghaRef({required this.id, required this.name});

  final String id;
  final String name;

  static SanghaRef? tryParse(Object? value) {
    if (value is! Map) return null;
    final id = jsonNonEmptyString(value['id']);
    final name = jsonNonEmptyString(value['name']);
    if (id == null || name == null) return null;
    return SanghaRef(id: id, name: name);
  }
}

/// Filtro por sangha del calendario y de los comunicados. `null` = «Todas».
typedef SanghaFilter = String?;
