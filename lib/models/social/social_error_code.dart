/// Códigos de rechazo del contrato K3 (`{ "error", "code" }`).
abstract final class SocialErrorCode {
  // 403
  static const muted = 'muted';
  static const banned = 'banned';
  static const notGroupMember = 'not_group_member';
  static const notAllowed = 'not_allowed';
  static const ownContent = 'own_content';

  // 404
  static const notFound = 'not_found';

  // 409
  static const nameRequired = 'name_required';
  static const rulesRequired = 'rules_required';
  static const nameLocked = 'name_locked';
  static const nameChangeTooSoon = 'name_change_too_soon';
  static const closed = 'closed';

  // 422
  static const nameInvalid = 'name_invalid';
  static const nameNotAllowed = 'name_not_allowed';
  static const invalidCode = 'invalid_code';
  static const blockedWord = 'blocked_word';

  // 429
  static const rateLimited = 'rate_limited';
}
