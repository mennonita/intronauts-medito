import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/live/chat_sync_controller.dart';
import 'package:medito/repositories/social/live/social_groups_repository.dart';

import '../fake_social_repository.dart';

SocialGroup chatGroup(
  String id, {
  String? name,
  bool joined = true,
  bool needsCode = false,
  int unread = 0,
  int members = 3,
  DateTime? lastMessageAt,
  SocialGroupKind kind = SocialGroupKind.general,
}) => SocialGroup(
  id: id,
  name: name ?? 'Grupo $id',
  kind: kind,
  joined: joined,
  needsCode: needsCode,
  unreadCount: unread,
  memberCount: members,
  lastMessageAt: lastMessageAt,
);

/// Servidor de grupos en memoria, con las mismas reglas del contrato K3:
/// `seq` por mensaje, `syncSeq` por cambio, cursor = último `syncSeq`,
/// `reset` cuando el cursor quedó atrás de lo purgado y llaves de envío que
/// no duplican.
///
/// Cada respuesta se calcula cuando «llega» la petición; [gates] la retiene
/// y [errors] la cambia por un fallo, por nombre de método: `fetchGroups`,
/// `joinGroup`, `leaveGroup`, `latest`, `after`, `before`, `sendMessage`,
/// `deleteMessage`, `markRead`.
class FakeSocialGroupsRepository implements SocialGroupsRepository {
  List<SocialGroup> groups = [];

  /// Código correcto de los grupos que lo piden.
  String code = 'LOTO';

  final _messages = <String, SocialChatMessage>{};
  final _receipts = <String, String>{};
  int lastSeq = 0;
  int lastSyncSeq = 0;
  int purgedSyncSeq = 0;

  /// Autores que bloqueé: sus mensajes llegan marcados y sin texto.
  final blocked = <String>{};

  /// Mensajes sin leer que reporta la última página; `null` = no lo dice.
  int? unreadCount;
  int unreadAfterRead = 0;
  int memberCount = 3;

  /// Tope de mensajes por sondeo, para probar páginas llenas.
  int? afterLimit;

  /// Respuestas preparadas para los siguientes sondeos (`after`).
  final afterPages = <SocialChatPage>[];

  /// Un envío que falla ([errors]) sí llegó al servidor: se perdió la
  /// respuesta.
  bool sendReachesServer = false;

  final errors = <String, Object>{};
  final gates = <String, Completer<void>>{};
  final calls = <String>[];
  final sent = <({String method, Map<String, Object?> args})>[];
  int _activePolls = 0;
  int maxActivePolls = 0;

  int count(String method) => calls.where((c) => c == method).length;

  List<Map<String, Object?>> argsOf(String method) => [
    for (final call in sent)
      if (call.method == method) call.args,
  ];

  Future<void> _enter(
    String method, [
    Map<String, Object?> args = const {},
  ]) async {
    calls.add(method);
    sent.add((method: method, args: args));
    final gate = gates[method];
    if (gate != null) await gate.future;
    final error = errors[method];
    if (error != null) throw error;
  }

  // ---- Lo que pasa «en el servidor» ----

  SocialChatMessage add({
    String? id,
    SocialAuthor? author,
    String body = 'Hola',
    bool mine = false,
    String? clientKey,
    DateTime? createdAt,
  }) {
    final seq = ++lastSeq;
    final message = SocialChatMessage(
      id: id ?? 'm$seq',
      seq: seq,
      syncSeq: ++lastSyncSeq,
      author: author ?? member(mine ? 'me' : 'u1', mine ? 'Yo' : 'Ana López'),
      body: body,
      createdAt: createdAt ?? kSocialNow,
      mine: mine,
      clientKey: clientKey,
    );
    _messages[message.id] = message;
    return message;
  }

  /// Cambia el estado de un mensaje, como lo haría la moderación.
  SocialChatMessage change(String id, SocialMessageStatus status) {
    final old = _messages[id]!;
    final deleted = status == SocialMessageStatus.deleted;
    return _messages[id] = SocialChatMessage(
      id: old.id,
      seq: old.seq,
      syncSeq: ++lastSyncSeq,
      author: deleted ? null : old.author,
      body: status == SocialMessageStatus.visible ? old.body : '',
      createdAt: old.createdAt,
      status: status,
      mine: old.mine,
      clientKey: old.clientKey,
    );
  }

  /// Purga los mensajes con `syncSeq` hasta [upTo]: un cursor menor recibe
  /// `reset`.
  void purge(int upTo) {
    _messages.removeWhere((_, m) => m.syncSeq <= upTo);
    purgedSyncSeq = upTo;
  }

  SocialChatMessage? serverCopy(String id) => _messages[id];

  SocialChatMessage _forReader(SocialChatMessage m) {
    final author = m.author;
    if (author == null || !blocked.contains(author.id)) return m;
    return SocialChatMessage(
      id: m.id,
      seq: m.seq,
      syncSeq: m.syncSeq,
      author: author,
      createdAt: m.createdAt,
      status: m.status,
      mine: m.mine,
      clientKey: m.clientKey,
      blockedByMe: true,
    );
  }

  List<SocialChatMessage> _bySeq() =>
      _messages.values.toList()..sort((a, b) => a.seq.compareTo(b.seq));

  SocialChatPage _page(int? after, int? before, int? limit) {
    if (after != null) {
      if (afterPages.isNotEmpty) return afterPages.removeAt(0);
      if (after < purgedSyncSeq) return const SocialChatPage.reset();
      final changed = _messages.values.where((m) => m.syncSeq > after).toList()
        ..sort((a, b) => a.syncSeq.compareTo(b.syncSeq));
      final size = afterLimit ?? limit ?? kChatPollPageSize;
      final rows = changed.take(size).toList();
      return SocialChatPage(
        messages: rows.map(_forReader).toList(),
        cursor: rows.isEmpty ? after : rows.last.syncSeq,
        hasMore: changed.length > rows.length,
        memberCount: memberCount,
        lastSeq: lastSeq,
        serverNow: kSocialNow,
      );
    }
    final all = _bySeq();
    final pool = before == null
        ? all
        : all.where((m) => m.seq < before).toList();
    final size = limit ?? kChatPageSize;
    final rows = pool.sublist(math.max(0, pool.length - size));
    return SocialChatPage(
      messages: rows.map(_forReader).toList(),
      cursor: before == null ? lastSyncSeq : null,
      hasMoreBefore: pool.length > rows.length,
      memberCount: memberCount,
      lastSeq: lastSeq,
      unreadCount: before == null ? unreadCount : null,
      serverNow: kSocialNow,
    );
  }

  // ---- Contrato ----

  @override
  Future<List<SocialGroup>> fetchGroups() async {
    final snapshot = [...groups];
    await _enter('fetchGroups');
    return snapshot;
  }

  @override
  Future<void> joinGroup(String groupId, {String? code}) async {
    await _enter('joinGroup', {'groupId': groupId, 'code': code});
    final target = groups.firstWhere((g) => g.id == groupId);
    if (target.needsCode && code != this.code) {
      throw const ApiRejectedError(statusCode: 422, code: 'invalid_code');
    }
    groups = [
      for (final g in groups)
        g.id == groupId
            ? g.copyWith(joined: true, memberCount: g.memberCount + 1)
            : g,
    ];
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    await _enter('leaveGroup', {'groupId': groupId});
    groups = [
      for (final g in groups) g.id == groupId ? g.copyWith(joined: false) : g,
    ];
  }

  @override
  Future<SocialChatPage> fetchMessages(
    String groupId, {
    int? after,
    int? before,
    int? limit,
  }) async {
    final method = after != null
        ? 'after'
        : before != null
        ? 'before'
        : 'latest';
    final page = _page(after, before, limit);
    if (after != null) {
      _activePolls++;
      maxActivePolls = math.max(maxActivePolls, _activePolls);
    }
    try {
      await _enter(method, {
        'groupId': groupId,
        'after': after,
        'before': before,
        'limit': limit,
      });
    } finally {
      if (after != null) _activePolls--;
    }
    return page;
  }

  @override
  Future<SocialChatMessage?> sendMessage(
    String groupId, {
    required String body,
    required String clientKey,
  }) async {
    SocialChatMessage? reply() {
      final known = _receipts[clientKey];
      if (known != null) return _messages[known];
      final message = add(body: body, mine: true, clientKey: clientKey);
      _receipts[clientKey] = message.id;
      return message;
    }

    final fails = errors.containsKey('sendMessage');
    final result = !fails || sendReachesServer ? reply() : null;
    await _enter('sendMessage', {
      'groupId': groupId,
      'body': body,
      'clientKey': clientKey,
    });
    return result;
  }

  @override
  Future<void> deleteMessage(String groupId, String messageId) async {
    await _enter('deleteMessage', {'groupId': groupId, 'messageId': messageId});
    change(messageId, SocialMessageStatus.deleted);
  }

  @override
  Future<int> markRead(String groupId, int seq) async {
    await _enter('markRead', {'groupId': groupId, 'seq': seq});
    return unreadAfterRead;
  }
}

/// Reemplazos para probar grupos y chat: servidor en memoria, reintentos sin
/// azar y llaves `key-1`, `key-2`…
Future<List<Override>> liveOverrides({
  required FakeSocialGroupsRepository groups,
  FakeSocialRepository? social,
  TestClock? clock,
  double jitter = 0,
}) async {
  var keys = 0;
  return [
    ...await socialOverrides(
      repository: social ?? FakeSocialRepository(),
      clock: clock,
    ),
    socialGroupsRepositoryProvider.overrideWithValue(groups),
    chatJitterProvider.overrideWithValue(() => jitter),
    chatClientKeyProvider.overrideWithValue(() => 'key-${++keys}'),
  ];
}

Future<Widget> liveTestApp({
  required FakeSocialGroupsRepository groups,
  required Widget child,
  FakeSocialRepository? social,
  TestClock? clock,
}) async {
  return ProviderScope(
    overrides: await liveOverrides(
      groups: groups,
      social: social,
      clock: clock,
    ),
    retry: (_, _) => null,
    child: MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}
