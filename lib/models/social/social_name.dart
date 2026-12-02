// Revisión local del nombre visible antes de mandarlo (D1). El servidor
// vuelve a revisar todo y además rechaza nombres reservados o del equipo.

/// Por qué un nombre no sirve, revisado en el teléfono.
enum SocialNameProblem { length, characters, words }

const kSocialNameMin = 2;
const kSocialNameMax = 60;

final _whitespace = RegExp(r'\s+');
final _allowed = RegExp(r"^[\p{L}\p{M} .'\-]+$", unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
final _mark = RegExp(r'\p{M}', unicode: true);

/// Largo del nombre sin contar los acentos separados (marcas combinantes).
/// Así «José» mide 4 escrito con «é» compuesta o con «e» más acento, igual
/// que después de la normalización NFC que hace el servidor (D1). El
/// teléfono no tiene un normalizador NFC: si hay duda, decide el servidor.
int socialNameLength(String name) => name.replaceAll(_mark, '').runes.length;

/// Quita espacios de los extremos, junta los repetidos y cambia el apóstrofo
/// tipográfico (’) por el recto, igual que `community_clean_name` (CM-84).
String normalizeSocialName(String raw) =>
    raw.trim().replaceAll(_whitespace, ' ').replaceAll('\u2019', "'");

/// `null` si el nombre se puede mandar: 2 a 60 caracteres, solo letras,
/// espacios, `.`, `'` y `-`, y al menos dos palabras de dos letras o más.
SocialNameProblem? checkSocialName(String raw) {
  final name = normalizeSocialName(raw);
  final length = socialNameLength(name);
  if (length < kSocialNameMin || length > kSocialNameMax) {
    return SocialNameProblem.length;
  }
  if (!_allowed.hasMatch(name)) return SocialNameProblem.characters;
  final words = name
      .split(' ')
      .where((word) => _letter.allMatches(word).length >= 2)
      .length;
  if (words < 2) return SocialNameProblem.words;
  return null;
}
