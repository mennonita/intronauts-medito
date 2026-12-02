import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/services/network/http_api_service.dart';

class _Client extends Fake implements HttpApiService {
  final responses = <String, Map<String, dynamic>>{};
  final gets = <({String path, Map<String, dynamic>? query})>[];
  final posts = <({String path, Object? body})>[];

  @override
  Future<Map<String, dynamic>> getRequest(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    gets.add((path: path, query: queryParams));
    return responses[path] ?? {};
  }

  @override
  Future<Map<String, dynamic>> postRequest(String path, {dynamic body}) async {
    posts.add((path: path, body: body));
    return responses[path] ?? {};
  }
}

void main() {
  late _Client client;
  late CommunityRepositoryImpl repository;

  setUp(() {
    client = _Client();
    repository = CommunityRepositoryImpl(client: client);
  });

  test(
    'features: lee banderas y donationUrl; lo desconocido queda falso',
    () async {
      client.responses['features'] = {
        'sanghas': true,
        'events': true,
        'announcements': 'yes',
        'texts': false,
        'donations': true,
        'donationUrl': 'https://example.org/donar',
      };
      final features = await repository.fetchFeatures();
      expect(features.sanghas, isTrue);
      expect(features.events, isTrue);
      expect(features.announcements, isFalse);
      expect(features.texts, isFalse);
      expect(features.showDonate, isTrue);
    },
  );

  test(
    'features: una página de donativos sin https no muestra Donar',
    () async {
      client.responses['features'] = {
        'donations': true,
        'donationUrl': 'http://example.org/donar',
      };
      final features = await repository.fetchFeatures();
      expect(features.showDonate, isFalse);
      expect(features.hasAny, isFalse);
    },
  );

  test('news: manda el cursor tal cual y lee nextCursor', () async {
    const cursor =
        '2026-12-01 18:30:00.123456+00|1b2c3d4e-0000-0000-0000-abcdef';
    client.responses['news'] = {
      'results': [
        {
          'id': 'n1',
          'title': 'Retiro',
          'body': 'Hola',
          'publishedAt': '2026-12-01T18:30:00Z',
          'sangha': null,
        },
      ],
      'nextCursor': 'siguiente|abc',
    };
    final page = await repository.fetchNews(sangha: 's1', cursor: cursor);
    expect(client.gets.single.path, 'news');
    expect(client.gets.single.query, {
      'limit': '20',
      'sangha': 's1',
      'cursor': cursor,
    });
    expect(page.results.single.title, 'Retiro');
    expect(page.results.single.sangha, isNull);
    expect(page.nextCursor, 'siguiente|abc');
  });

  test('news: sin filtro ni cursor no manda esos parámetros', () async {
    client.responses['news'] = {'results': [], 'nextCursor': null};
    final page = await repository.fetchNews();
    expect(client.gets.single.query, {'limit': '20'});
    expect(page.nextCursor, isNull);
  });

  test(
    'events: manda la ventana en UTC y el filtro; cancelado se marca',
    () async {
      client.responses['events'] = {
        'results': [
          {
            'id': 'e2',
            'title': 'Después',
            'startsAt': '2026-12-10T02:00:00Z',
            'endsAt': '2026-12-10T03:00:00Z',
            'status': 'cancelled',
            'sangha': {'id': 's1', 'name': 'Puebla'},
          },
          {
            'id': 'e1',
            'title': 'Antes',
            'startsAt': '2026-12-05T02:00:00Z',
            'endsAt': '2026-12-05T03:00:00Z',
            'status': 'published',
            'sangha': null,
          },
          {'id': 'malo'},
        ],
      };
      final from = DateTime.utc(2026, 12, 1);
      final to = DateTime.utc(2027, 2, 1);
      final events = await repository.fetchEvents(
        from: from,
        to: to,
        sangha: 'general',
      );
      expect(client.gets.single.query, {
        'from': '2026-12-01T00:00:00.000Z',
        'to': '2027-02-01T00:00:00.000Z',
        'sangha': 'general',
      });
      expect(events.map((e) => e.id), ['e1', 'e2']);
      expect(events.last.cancelled, isTrue);
      expect(events.last.sangha?.name, 'Puebla');
    },
  );

  test('print-link: manda las opciones elegidas y devuelve la URL', () async {
    repository = CommunityRepositoryImpl(client: client, allowHttpLinks: true);
    client.responses['texts/t%201/print-link'] = {
      'url': 'http://192.168.100.6:8814/medito/print/abc.def',
    };
    final uri = await repository.createPrintLink(
      't 1',
      const PrintOptions(phonetics: false, tibetan: true, translation: true),
    );
    expect(client.posts.single.path, 'texts/t%201/print-link');
    expect(client.posts.single.body, {
      'phonetics': false,
      'tibetan': true,
      'translation': true,
    });
    expect(uri.toString(), 'http://192.168.100.6:8814/medito/print/abc.def');
  });

  group('print-link en producción (servidor https)', () {
    const options = PrintOptions(
      phonetics: true,
      tibetan: true,
      translation: true,
    );

    setUp(() {
      repository = CommunityRepositoryImpl(
        client: client,
        allowHttpLinks: false,
      );
    });

    test('rechaza un enlace http', () async {
      client.responses['texts/t1/print-link'] = {
        'url': 'http://192.168.100.6:8814/medito/print/abc.def',
      };
      await expectLater(
        repository.createPrintLink('t1', options),
        throwsA(isA<AppError>()),
      );
    });

    test('acepta un enlace https', () async {
      client.responses['texts/t1/print-link'] = {
        'url': 'https://casatibet.example.org/medito/print/abc.def',
      };
      final uri = await repository.createPrintLink('t1', options);
      expect(uri.scheme, 'https');
    });

    test('rechaza otros esquemas', () async {
      client.responses['texts/t1/print-link'] = {'url': 'javascript:alert(1)'};
      await expectLater(
        repository.createPrintLink('t1', options),
        throwsA(isA<AppError>()),
      );
    });
  });

  test(
    'print-link: fuera de producción acepta http (red local de pruebas)',
    () async {
      repository = CommunityRepositoryImpl(
        client: client,
        allowHttpLinks: true,
      );
      client.responses['texts/t1/print-link'] = {
        'url': 'http://192.168.100.6:8814/medito/print/abc.def',
      };
      final uri = await repository.createPrintLink(
        't1',
        const PrintOptions(phonetics: true, tibetan: false, translation: true),
      );
      expect(uri.scheme, 'http');
    },
  );

  test(
    'text detail: conserva saltos de línea y omite bloques vacíos',
    () async {
      client.responses['texts/t1'] = {
        'id': 't1',
        'title': 'Dedicatoria',
        'body': 'Intro',
        'blocks': [
          {'id': 'b1', 'translation': 'Por este mérito\nque todos los seres'},
          {'id': 'b2'},
        ],
        'relatedTracks': [
          {'id': 'tr1', 'title': 'Refugio guiado', 'coverUrl': null},
        ],
      };
      final text = await repository.fetchText('t1');
      expect(
        text.blocks.single.translation,
        'Por este mérito\nque todos los seres',
      );
      expect(text.hasTranslation, isTrue);
      expect(text.hasTibetan, isFalse);
      expect(text.relatedTracks.single.id, 'tr1');
    },
  );

  group('qué compilaciones aceptan enlaces http', () {
    test('lanzamiento de producción: no', () {
      expect(insecureLinksAllowedFor(debug: false, flavor: 'prod'), isFalse);
      expect(insecureLinksAllowedFor(debug: false, flavor: null), isFalse);
    });

    test('depuración o sabor dev: sí', () {
      expect(insecureLinksAllowedFor(debug: true, flavor: 'prod'), isTrue);
      expect(insecureLinksAllowedFor(debug: false, flavor: 'dev'), isTrue);
    });
  });
}
