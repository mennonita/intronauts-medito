import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/views/community/widgets/open_external.dart';

/// Markdown de un comunicado, sin cargar nada por su cuenta:
/// - Las imágenes (de internet, archivo o recurso) nunca se cargan; se
///   muestra su texto alternativo o nada.
/// - Los enlaces solo se abren al tocarlos, en el navegador del sistema, y
///   únicamente si son `https`.
class SafeMarkdown extends ConsumerWidget {
  const SafeMarkdown({super.key, required this.data, this.style});

  final String data;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = style ?? Theme.of(context).textTheme.bodyLarge;
    return MarkdownBody(
      data: data,
      selectable: true,
      sizedImageBuilder: (config) {
        final alt = config.alt?.trim();
        if (alt == null || alt.isEmpty) return const SizedBox.shrink();
        return Text(alt, style: base?.copyWith(fontStyle: FontStyle.italic));
      },
      onTapLink: (text, href, title) {
        final uri = safeLinkUri(href);
        if (uri == null) return;
        openExternal(context, ref.read(externalUrlLauncherProvider), uri);
      },
      styleSheet: buildMarkdownStyleSheet(context).copyWith(
        p: base,
        a: base?.copyWith(decoration: TextDecoration.underline),
        textAlign: WrapAlignment.start,
      ),
    );
  }
}

/// El enlace solo si es `https` con servidor; cualquier otro esquema
/// (http, file, mailto, javascript, rutas internas…) se ignora.
Uri? safeLinkUri(String? href) {
  if (href == null) return null;
  final uri = Uri.tryParse(href.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return uri;
}
