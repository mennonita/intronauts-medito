import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/community/community_json.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/services/network/http_api_service.dart';

/// Acceso a `/medito/v1/community/groups` (contrato K3). Los rechazos con
/// motivo llegan como [ApiRejectedError].
abstract class SocialGroupsRepository {
  Future<List<SocialGroup>> fetchGroups();

  /// Entra a un grupo; [code] solo cuando el grupo lo pide.
  Future<void> joinGroup(String groupId, {String? code});

  Future<void> leaveGroup(String groupId);

  /// Mensajes de un grupo, en uno de tres modos:
  /// - sin [after] ni [before]: la última página;
  /// - [before]: historial anterior a ese `seq`;
  /// - [after]: los cambios posteriores a ese cursor.
  Future<SocialChatPage> fetchMessages(
    String groupId, {
    int? after,
    int? before,
    int? limit,
  });

  /// Envía un mensaje. Con la misma [clientKey] el servidor regresa el que
  /// ya tenía. `null` = era el reintento de algo ya borrado y el servidor no
  /// mandó su lápida.
  Future<SocialChatMessage?> sendMessage(
    String groupId, {
    required String body,
    required String clientKey,
  });

  Future<void> deleteMessage(String groupId, String messageId);

  /// Marca leído hasta [seq]; regresa cuántos quedan sin leer.
  Future<int> markRead(String groupId, int seq);
}

class SocialGroupsRepositoryImpl implements SocialGroupsRepository {
  SocialGroupsRepositoryImpl({required this.client});

  final HttpApiService client;

  static String _group(String id) =>
      '${HTTPConstants.socialGroups}/${Uri.encodeComponent(id)}';

  @override
  Future<List<SocialGroup>> fetchGroups() async {
    final response = await client.getRequest(HTTPConstants.socialGroups);
    return [
      for (final raw in jsonObjectList(response['results']))
        ?SocialGroup.tryParse(raw),
    ];
  }

  @override
  Future<void> joinGroup(String groupId, {String? code}) async {
    final trimmed = code?.trim();
    await client.postRequest(
      '${_group(groupId)}/join',
      body: {if (trimmed != null && trimmed.isNotEmpty) 'code': trimmed},
    );
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    await client.postRequest('${_group(groupId)}/leave', body: const {});
  }

  @override
  Future<SocialChatPage> fetchMessages(
    String groupId, {
    int? after,
    int? before,
    int? limit,
  }) async {
    assert(after == null || before == null, 'Usa after o before, no los dos');
    final response = await client.getRequest(
      '${_group(groupId)}/messages',
      queryParams: {
        if (after != null) 'after': '$after',
        if (before != null) 'before': '$before',
        if (limit != null) 'limit': '$limit',
      },
    );
    return SocialChatPage.fromJson(response);
  }

  @override
  Future<SocialChatMessage?> sendMessage(
    String groupId, {
    required String body,
    required String clientKey,
  }) async {
    final response = await client.postRequest(
      '${_group(groupId)}/messages',
      body: {'body': body, 'clientKey': clientKey},
    );
    final raw = response['message'];
    final message = raw is Map
        ? SocialChatMessage.tryParse(Map<String, dynamic>.from(raw))
        : null;
    if (message != null) return message;
    if (response['deleted'] == true) return null;
    // Sin mensaje no se sabe si llegó: queda pendiente para reintentar.
    throw const UnknownError();
  }

  @override
  Future<void> deleteMessage(String groupId, String messageId) async {
    await client.deleteRequest(
      '${_group(groupId)}/messages/${Uri.encodeComponent(messageId)}',
    );
  }

  @override
  Future<int> markRead(String groupId, int seq) async {
    final response = await client.postRequest(
      '${_group(groupId)}/read',
      body: {'seq': seq},
    );
    final count = response['unreadCount'];
    return count is num ? count.toInt() : 0;
  }
}

final socialGroupsRepositoryProvider = Provider<SocialGroupsRepository>((ref) {
  return SocialGroupsRepositoryImpl(client: HttpApiService());
});
