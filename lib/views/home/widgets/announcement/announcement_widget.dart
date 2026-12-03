import 'package:medito/constants/constants.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/models/home/announcement/announcement_model.dart';
import 'package:medito/providers/home/announcement_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/views/community/news_detail_view.dart';
import 'package:medito/views/home/home_styles.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/routes/routes.dart';
import 'package:medito/services/analytics/firebase_analytics_service.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/widgets/widgets.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// El comunicado completo detrás del aviso de Inicio, o `null` si el servidor
/// no lo manda (avisos que no son comunicados).
NewsItem? announcementNewsItem(AnnouncementModel announcement) {
  return NewsItem.tryParse({
    'id': announcement.id,
    'title': announcement.title,
    'body': announcement.body,
    'publishedAt': announcement.publishedAt,
    'expiresAt': announcement.expiresAt,
    'sangha': announcement.sangha,
  });
}

/// Busca [id] entre los comunicados que el servidor sirve hoy. `null` si ya
/// no está (archivado o retirado): el aviso de Inicio puede ser viejo.
Future<NewsItem?> findServedNews(
  CommunityRepository repository,
  String id, {
  int maxPages = 5,
}) async {
  String? cursor;
  for (var page = 0; page < maxPages; page++) {
    final result = await repository.fetchNews(cursor: cursor, limit: 50);
    for (final item in result.results) {
      if (item.id == id) return item;
    }
    cursor = result.nextCursor;
    if (cursor == null) break;
  }
  return null;
}

/// Texto sin enlaces Markdown (`[texto](url)` → `texto`): en un comunicado,
/// tocar el aviso abre su detalle, no un enlace del título.
String announcementPlainTitle(String text) => text.replaceAllMapped(
  RegExp(r'\[([^\]]*)\]\([^)]*\)'),
  (match) => match.group(1) ?? '',
);

class AnnouncementWidget extends ConsumerStatefulWidget {
  const AnnouncementWidget({
    super.key,
    required this.announcement,
    this.onPressedDismiss,
  });

  final AnnouncementModel announcement;
  final void Function()? onPressedDismiss;

  @override
  ConsumerState<AnnouncementWidget> createState() => _AnnouncementWidgetState();
}

class _AnnouncementWidgetState extends ConsumerState<AnnouncementWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _sizeAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    // Reverse curves are the mirrors of the forward ones: reversing through
    // an ease-out plays it backwards, so the dismiss would start slow and
    // speed up into the collapse. The mirrors decelerate on the way out too.
    _sizeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  bool _openingNews = false;

  /// Abre el comunicado solo si el servidor todavía lo sirve.
  Future<void> _openNews(NewsItem item) async {
    if (_openingNews) return;
    _openingNews = true;
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    NewsItem? current;
    try {
      current = await findServedNews(
        ref.read(communityRepositoryProvider),
        item.id,
      );
    } catch (_) {
      if (mounted) showSnackBar(context, l10n.announcementOpenFailed);
      return;
    } finally {
      _openingNews = false;
    }
    if (!mounted) return;
    if (current == null) {
      showSnackBar(context, l10n.announcementUnavailable);
      // El aviso era viejo: se recarga para quitarlo de Inicio.
      ref.invalidate(fetchLatestAnnouncementProvider);
      return;
    }
    final served = current;
    await navigator.push(
      MaterialPageRoute(builder: (_) => NewsDetailView(item: served)),
    );
  }

  void _handleDismiss() {
    _animationController.reverse().then((_) {
      widget.onPressedDismiss?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.announcement.text == null) {
      return const SizedBox.shrink();
    }
    final newsItem = announcementNewsItem(widget.announcement);
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _iconBadge(context),
        width16,
        _text(context, news: newsItem),
      ],
    );

    // The retheme uses one flat card surface everywhere; the announcement
    // follows it instead of the server-supplied colours, which read as a
    // heavy block against the rest of the home screen.
    return SizeTransition(
      sizeFactor: _sizeAnimation,
      alignment: AlignmentDirectional.topStart,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Padding(
          padding: const EdgeInsets.only(
            top: padding8,
            left: padding16,
            right: padding16,
            bottom: padding16,
          ),
          child: _GlassCard(
            child: Padding(
              padding: const EdgeInsets.only(
                left: padding20,
                right: padding20,
                bottom: padding12,
                top: padding20,
              ),
              child: Column(
                children: [
                  // Si es un comunicado, tocar el texto abre su detalle.
                  if (newsItem == null)
                    content
                  else
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: const ValueKey('announcement_open_detail'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _openNews(newsItem),
                        child: content,
                      ),
                    ),
                  height16,
                  _actionBtn(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Leading badge that marks the card as an announcement.
  Widget _iconBadge(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onSurface.withValues(alpha: 0.08),
      ),
      child: Icon(
        Icons.campaign_rounded,
        size: 20,
        color: onSurface.withValues(alpha: 0.85),
      ),
    );
  }

  Row _actionBtn(BuildContext context) {
    final theme = Theme.of(context);

    var actionWidgets = <Widget>[
      TextButton(
        onPressed: _handleDismiss,
        child: Text(
          AppLocalizations.of(context)!.dismiss,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ),
      width4,
    ];

    if (widget.announcement.ctaPath != null) {
      // Themed ElevatedButton: accent fill with the accent's own foreground.
      actionWidgets.add(
        ElevatedButton(
          onPressed: () => _handleCtaTitlePress(context),
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(8)),
          child: Text(widget.announcement.ctaTitle ?? ''),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: actionWidgets,
    );
  }

  Flexible _text(BuildContext context, {NewsItem? news}) {
    var markDownTheme = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    );

    // Comunicado: el título va como texto simple, sin enlaces que ganen el
    // toque al detalle.
    if (news != null) {
      return Flexible(
        child: Text(
          announcementPlainTitle(news.title),
          style: markDownTheme?.copyWith(fontWeight: FontWeight.w500),
        ),
      );
    }

    return Flexible(
      child: MarkdownWidget(
        body: widget.announcement.text ?? '',
        selectable: true,
        textAlign: WrapAlignment.start,
        a: markDownTheme?.copyWith(
          decoration: TextDecoration.underline,
          fontWeight: FontWeight.w700,
        ),
        p: markDownTheme?.copyWith(fontWeight: FontWeight.w500),
      ),
    );
  }

  void _handleCtaTitlePress(BuildContext context) async {
    var path = widget.announcement.ctaPath;
    var type = widget.announcement.ctaType;
    var isDonation =
        type == 'donation' ||
        (type == TypeConstants.route && path == RouteConstants.donation);
    await handleNavigation(
      type,
      [path.toString().getIdFromPath(), path],
      context,
      ref: ref,
      sourceRouteName: isDonation
          ? FirebaseAnalyticsService.paywallSourceAnnouncement
          : null,
    );
  }
}

/// Frosted, translucent card for the announcement, so the hero image shows
/// softly through it instead of a solid block.
class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(kHomeCardRadius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.cardColor.withValues(alpha: 0.72),
            borderRadius: radius,
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.08),
              width: 0.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
