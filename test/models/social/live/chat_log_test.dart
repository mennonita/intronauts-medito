import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/social/live/chat_log.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_models.dart';

final _at = DateTime.utc(2026, 12, 2, 12);

SocialChatMessage _message(
  String id, {
  required int seq,
  required int syncSeq,
  String body = 'Hola',
  SocialMessageStatus status = SocialMessageStatus.visible,
  String? clientKey,
  bool mine = false,
}) => SocialChatMessage(
  id: id,
  seq: seq,
  syncSeq: syncSeq,
  author: const SocialAuthor(id: 'u1', name: 'Ana López'),
  body: status == SocialMessageStatus.visible ? body : '',
  createdAt: _at,
  status: status,
  mine: mine,
  clientKey: clientKey,
);

ChatPendingMessage _pending(String key, {DateTime? at}) =>
    ChatPendingMessage(clientKey: key, body: 'Hola', firstAttemptAt: at ?? _at);

void main() {
  group('ChatLog', () {
    test('guarda por id y ordena por seq', () {
      final log = ChatLog();
      log.mergeAll([
        _message('b', seq: 2, syncSeq: 2),
        _message('a', seq: 1, syncSeq: 1),
      ]);
      expect(log.messages.map((m) => m.id), ['a', 'b']);
      expect(log.oldestSeq, 1);
      expect(log.newestSeq, 2);
    });

    test('una copia solo reemplaza a la local si su syncSeq es mayor', () {
      final log = ChatLog();
      log.merge(_message('a', seq: 1, syncSeq: 5, body: 'nuevo'));
      // Igual o menor: se ignora.
      expect(log.merge(_message('a', seq: 1, syncSeq: 5, body: 'otro')), false);
      expect(
        log.merge(_message('a', seq: 1, syncSeq: 4, body: 'viejo')),
        false,
      );
      expect(log.find('a')!.body, 'nuevo');
      // Mayor: reemplaza.
      expect(
        log.merge(
          _message(
            'a',
            seq: 1,
            syncSeq: 6,
            status: SocialMessageStatus.removed,
          ),
        ),
        true,
      );
      expect(log.find('a')!.status, SocialMessageStatus.removed);
      expect(log.messages, hasLength(1));
    });

    test('el pendiente se empareja por clientKey y luego vive por id', () {
      final log = ChatLog()..addPending(_pending('k1'));
      expect(log.pending, hasLength(1));
      final changed = log.merge(
        _message('a', seq: 1, syncSeq: 1, clientKey: 'k1', mine: true),
      );
      expect(changed, true);
      expect(log.pending, isEmpty);
      expect(log.find('a')!.clientKey, 'k1');
    });

    test(
      'el retiro que llegó por sondeo no se pierde con la respuesta del envío',
      () {
        final log = ChatLog()..addPending(_pending('k1'));
        // El sondeo trae el mensaje ya retirado por moderación.
        log.merge(
          _message(
            'a',
            seq: 1,
            syncSeq: 12,
            status: SocialMessageStatus.removed,
            clientKey: 'k1',
            mine: true,
          ),
        );
        // Después llega la respuesta del POST, más vieja.
        log.merge(
          _message('a', seq: 1, syncSeq: 11, clientKey: 'k1', mine: true),
        );
        expect(log.pending, isEmpty);
        expect(log.messages, hasLength(1));
        expect(log.find('a')!.status, SocialMessageStatus.removed);
        expect(log.find('a')!.body, isEmpty);
      },
    );

    test('el cursor nunca baja', () {
      final log = ChatLog();
      expect(log.cursor, isNull);
      log.advanceCursor(7);
      log.advanceCursor(3);
      log.advanceCursor(null);
      expect(log.cursor, 7);
      log.advanceCursor(9);
      expect(log.cursor, 9);
    });

    test('reset tira el historial y el cursor, y conserva lo pendiente', () {
      final log = ChatLog()
        ..merge(_message('a', seq: 1, syncSeq: 1))
        ..advanceCursor(1)
        ..addPending(_pending('k1'))
        ..hasMoreBefore = true;
      log.reset();
      expect(log.messages, isEmpty);
      expect(log.cursor, isNull);
      expect(log.hasMoreBefore, false);
      expect(log.pending.single.clientKey, 'k1');
    });

    test('patch cambia la fila sin tocar su syncSeq', () {
      final log = ChatLog()..merge(_message('a', seq: 1, syncSeq: 3));
      log.patch('a', (m) => m.asDeleted());
      expect(log.find('a')!.status, SocialMessageStatus.deleted);
      expect(log.find('a')!.syncSeq, 3);
      expect(log.find('a')!.author, isNull);
      // La lápida del servidor (syncSeq mayor) la reemplaza.
      log.merge(
        _message('a', seq: 1, syncSeq: 4, status: SocialMessageStatus.deleted),
      );
      expect(log.find('a')!.syncSeq, 4);
    });
  });

  group('ChatPendingMessage', () {
    test(
      'se puede reintentar menos de 24 horas después del primer intento',
      () {
        final item = _pending('k1');
        expect(item.canRetryAt(_at), true);
        expect(
          item.canRetryAt(_at.add(const Duration(hours: 23, minutes: 59))),
          true,
        );
        expect(item.canRetryAt(_at.add(const Duration(hours: 24))), false);
        // Reloj atrasado: no se sabe cuánto pasó.
        expect(
          item.canRetryAt(_at.subtract(const Duration(minutes: 1))),
          false,
        );
      },
    );
  });

  group('lectura del contrato', () {
    test('grupo', () {
      final group = SocialGroup.tryParse({
        'id': 'g1',
        'name': 'Sangha Centro',
        'description': null,
        'kind': 'sangha',
        'sangha': {'id': 's1', 'name': 'Centro'},
        'joinMode': 'code',
        'memberCount': 12,
        'joined': true,
        'unreadCount': 4,
        'lastMessageAt': '2026-12-02T10:00:00.000000Z',
      })!;
      expect(group.kind, SocialGroupKind.sangha);
      expect(group.sanghaName, 'Centro');
      expect(group.needsCode, true);
      expect(group.memberCount, 12);
      expect(group.joined, true);
      expect(group.unreadCount, 4);
      expect(group.lastMessageAt, DateTime.utc(2026, 12, 2, 10));
      expect(SocialGroup.tryParse({'id': 'g1'}), isNull);
      // Un tipo desconocido no rompe la lista.
      expect(
        SocialGroup.tryParse({'id': 'g', 'name': 'G', 'kind': 'x'})!.kind,
        SocialGroupKind.general,
      );
    });

    Map<String, dynamic> wire({
      String status = 'visible',
      bool blocked = false,
      Object? author = const {'id': 'u1', 'name': 'Ana López', 'staff': true},
    }) => {
      'id': 'm1',
      'seq': 3,
      'syncSeq': 9,
      'author': author,
      'body': 'Texto',
      'createdAt': '2026-12-02T10:00:00.000000Z',
      'status': status,
      'mine': false,
      'blockedByMe': blocked,
    };

    test('mensaje visible, con insignia del equipo', () {
      final message = SocialChatMessage.tryParse(wire())!;
      expect(message.seq, 3);
      expect(message.syncSeq, 9);
      expect(message.body, 'Texto');
      expect(message.author!.staff, true);
      expect(message.hasText, true);
      expect(message.clientKey, isNull);
    });

    test('lo retirado, borrado o bloqueado nunca guarda texto', () {
      expect(SocialChatMessage.tryParse(wire(status: 'removed'))!.body, '');
      final deleted = SocialChatMessage.tryParse(
        wire(status: 'deleted', author: null),
      )!;
      expect(deleted.body, '');
      expect(deleted.author, isNull);
      final blocked = SocialChatMessage.tryParse(wire(blocked: true))!;
      expect(blocked.body, '');
      expect(blocked.blockedByMe, true);
      expect(blocked.hasText, false);
    });

    test('un mensaje con campos rotos se descarta', () {
      expect(SocialChatMessage.tryParse(wire()..remove('syncSeq')), isNull);
      expect(SocialChatMessage.tryParse(wire(status: 'held')), isNull);
      expect(SocialChatMessage.tryParse(wire()..['createdAt'] = 5), isNull);
    });

    test('página: cursor como texto, estado del grupo y reset', () {
      final page = SocialChatPage.fromJson({
        'messages': [wire(), 'basura', wire(status: 'held')],
        'cursor': '42',
        'hasMore': true,
        'hasMoreBefore': true,
        'group': {'status': 'active', 'memberCount': 7, 'lastSeq': 3},
        'unreadCount': 2,
        'serverNow': '2026-12-02T10:00:05.000000Z',
      });
      expect(page.reset, false);
      expect(page.messages, hasLength(1));
      expect(page.cursor, 42);
      expect(page.hasMore, true);
      expect(page.hasMoreBefore, true);
      expect(page.archived, false);
      expect(page.memberCount, 7);
      expect(page.unreadCount, 2);

      expect(SocialChatPage.fromJson({'reset': true}).reset, true);
      final history = SocialChatPage.fromJson({
        'messages': <Object>[],
        'cursor': null,
        'group': {'status': 'archived', 'memberCount': 0, 'lastSeq': 0},
      });
      expect(history.cursor, isNull);
      expect(history.archived, true);
    });
  });
}
