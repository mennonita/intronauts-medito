import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/constants/network_constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

enum PolicyTab { privacy, terms }

/// Documento legal publicado (`privacy` o `terms`) servido por `/public/policies`.
class PublicPolicyDocument {
  const PublicPolicyDocument({
    required this.kind,
    required this.title,
    required this.body,
    this.version,
    this.locale,
    this.publishedAt,
  });

  final String kind;
  final String title;
  final String body;
  final int? version;
  final String? locale;
  final String? publishedAt;

  factory PublicPolicyDocument.fromJson(Map<String, dynamic> json) {
    final rawVersion = json['version'];
    return PublicPolicyDocument(
      kind: json['kind']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      version: rawVersion is num ? rawVersion.toInt() : null,
      locale: json['locale']?.toString(),
      publishedAt: json['publishedAt']?.toString(),
    );
  }
}

/// Par de políticas públicas devuelto por `GET /public/policies?format=json`.
class PublicPoliciesPayload {
  const PublicPoliciesPayload({this.privacy, this.terms});

  final PublicPolicyDocument? privacy;
  final PublicPolicyDocument? terms;

  factory PublicPoliciesPayload.fromJson(Map<String, dynamic> json) {
    final privacyRaw = json['privacy'];
    final termsRaw = json['terms'];
    return PublicPoliciesPayload(
      privacy: privacyRaw is Map<String, dynamic>
          ? PublicPolicyDocument.fromJson(privacyRaw)
          : null,
      terms: termsRaw is Map<String, dynamic>
          ? PublicPolicyDocument.fromJson(termsRaw)
          : null,
    );
  }
}

/// Construye la URL absoluta de `/public/policies?format=json` a partir del
/// origen configurado en `contentBaseUrl`.
Uri? resolvePublicPoliciesUri({
  String? baseUrl,
  String locale = 'es-MX',
}) {
  final rawBase = (baseUrl ?? contentBaseUrl).trim();
  if (rawBase.isEmpty) return null;
  final parsed = Uri.tryParse(rawBase);
  if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) return null;
  return Uri(
    scheme: parsed.scheme,
    host: parsed.host,
    port: parsed.hasPort ? parsed.port : null,
    path: '/public/policies',
    queryParameters: {'format': 'json', 'locale': locale},
  );
}

typedef PublicPoliciesFetcher = Future<PublicPoliciesPayload> Function(
  String locale,
);

Future<PublicPoliciesPayload> _defaultFetchPublicPolicies(String locale) async {
  final uri = resolvePublicPoliciesUri(locale: locale);
  if (uri == null) {
    throw StateError('No hay URL de API configurada para políticas públicas.');
  }

  final client = HttpClient()..connectionTimeout = kTimeoutDuration;
  try {
    final request = await client.getUrl(uri).timeout(kTimeoutDuration);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(kTimeoutDuration);
    final body = await utf8.decodeStream(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Formato inesperado en /public/policies');
    }
    return PublicPoliciesPayload.fromJson(decoded);
  } finally {
    client.close(force: true);
  }
}

final publicPoliciesFetcherProvider = Provider<PublicPoliciesFetcher>((ref) {
  return _defaultFetchPublicPolicies;
});

/// Visor en la app de Aviso de Privacidad y Términos de Uso (A-13).
///
/// Consulta `GET /public/policies?format=json` con tipografía legible (18pt+) y
/// copia de respaldo clara si el dispositivo está sin conexión.
class PolicyViewerScreen extends ConsumerStatefulWidget {
  const PolicyViewerScreen({
    super.key,
    this.initialTab = PolicyTab.privacy,
  });

  final PolicyTab initialTab;

  @override
  ConsumerState<PolicyViewerScreen> createState() => _PolicyViewerScreenState();
}

class _PolicyViewerScreenState extends ConsumerState<PolicyViewerScreen> {
  late PolicyTab _tab = widget.initialTab;
  PublicPoliciesPayload? _payload;
  bool _loading = true;
  bool _offlineFallback = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadPolicies();
    });
  }

  String _currentLocaleTag() {
    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'es';
    return lang == 'en' ? 'en-US' : 'es-MX';
  }

  Future<void> _loadPolicies() async {
    setState(() {
      _loading = true;
      _offlineFallback = false;
    });
    try {
      final fetcher = ref.read(publicPoliciesFetcherProvider);
      final data = await fetcher(_currentLocaleTag());
      if (!mounted) return;
      setState(() {
        _payload = data;
        _loading = false;
      });
    } catch (e) {
      AppLogger.w('LEGAL', 'No se pudieron cargar las políticas públicas: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _offlineFallback = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);
    final selectedDoc = _tab == PolicyTab.privacy
        ? _payload?.privacy
        : _payload?.terms;
    final docTitle = selectedDoc != null && selectedDoc.title.trim().isNotEmpty
        ? selectedDoc.title
        : (_tab == PolicyTab.privacy
              ? l10n.policyFallbackPrivacyTitle
              : l10n.policyFallbackTermsTitle);
    final docBody = selectedDoc != null && selectedDoc.body.trim().isNotEmpty
        ? selectedDoc.body
        : (_tab == PolicyTab.privacy
              ? l10n.policyFallbackPrivacyBody
              : l10n.policyFallbackTermsBody);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.policyViewerTitle)),
      body: SafeArea(
        child: AdaptivePageBody(
          maxWidth: 760,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding12,
                  padding16,
                  padding8,
                ),
                child: SegmentedButton<PolicyTab>(
                  key: const ValueKey('policy_tab_selector'),
                  segments: [
                    ButtonSegment<PolicyTab>(
                      value: PolicyTab.privacy,
                      label: Text(l10n.policyTabPrivacy),
                    ),
                    ButtonSegment<PolicyTab>(
                      value: PolicyTab.terms,
                      label: Text(l10n.policyTabTerms),
                    ),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    setState(() => _tab = selection.first);
                  },
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        key: const ValueKey('policy_viewer_scroll'),
                        padding: const EdgeInsets.all(padding24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_offlineFallback) ...[
                              Container(
                                key: const ValueKey('policy_offline_banner'),
                                width: double.infinity,
                                padding: const EdgeInsets.all(padding12),
                                margin: const EdgeInsets.only(bottom: padding16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.onSurface
                                      .withOpacityValue(0.06),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.policyOfflineNotice,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(color: muted),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      key: const ValueKey('policy_retry_button'),
                                      onPressed: _loadPolicies,
                                      child: Text(l10n.policyRetry),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            Text(
                              docTitle,
                              key: const ValueKey('policy_document_title'),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (selectedDoc?.version != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                l10n.policyVersionLabel(selectedDoc!.version!),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: muted,
                                ),
                              ),
                            ],
                            const SizedBox(height: padding16),
                            SelectableText(
                              docBody,
                              key: const ValueKey('policy_document_body'),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontSize: 18,
                                height: 1.65,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
