import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:medito/constants/constants.dart';
import 'package:shimmer/shimmer.dart';

class NetworkImageWidget extends StatelessWidget {
  final String url;
  final double? height, width;
  final bool shouldCache;
  final Gradient? gradient;
  final Widget? errorWidget;
  const NetworkImageWidget({
    super.key,
    required this.url,
    this.height,
    this.width,
    this.shouldCache = false,
    this.gradient,
    this.errorWidget,
  });

  static final Map<double, String> _resolutionSuffixes = {
    3.0: '_3x.webp',
    2.0: '_2x.webp',
    1.0: '_1x.webp',
  };

  String _getWebPImageUrl(BuildContext context, String imagePath) {
    var pixelRatio = MediaQuery.of(context).devicePixelRatio;
    var suffix = _resolutionSuffixes.entries
        .firstWhere(
          (entry) => pixelRatio >= entry.key,
          orElse: () => _resolutionSuffixes.entries.last,
        )
        .value;

    return '$contentBaseUrl$imagePath$suffix';
  }

  @override
  Widget build(BuildContext context) {
    // Sin imagen (contenido sin portada) o de un dominio muerto: no se pide
    // nada a la red y se muestra la portada de reemplazo.
    if (url.trim().isEmpty || HTTPConstants.isDeadDomain(url)) {
      return errorWidget ?? _coverPlaceholder();
    }

    var scaledImageUrl = url.startsWith('http')
        ? url
        : _getWebPImageUrl(context, url);
    var originalImageUrl = url.startsWith('http') ? url : '$contentBaseUrl$url';

    return scaledImageUrl.endsWith('.svg')
        ? _buildSvgImage(scaledImageUrl)
        : shouldCache
        ? _buildCachedImage(scaledImageUrl, originalImageUrl)
        : _buildNetworkImage(scaledImageUrl, originalImageUrl);
  }

  Widget _buildSvgImage(String url) {
    return SvgPicture.network(
      url,
      fit: BoxFit.contain,
      height: height,
      width: width,
      placeholderBuilder: (context) => _shimmerLoading(),
      // Sin esto, un 404 se quedaba cargando para siempre.
      errorBuilder: (context, error, stackTrace) =>
          errorWidget ?? _coverPlaceholder(),
    );
  }

  Widget _buildCachedImage(String scaledUrl, String originalUrl) {
    return CachedNetworkImage(
      imageUrl: scaledUrl,
      imageBuilder: (context, imageProvider) => Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
        ),
        foregroundDecoration: BoxDecoration(gradient: gradient),
      ),
      placeholder: (_, _) => _shimmerLoading(),
      errorWidget: (context, url, error) {
        // If scaled image fails, try original
        if (url != originalUrl) {
          return CachedNetworkImage(
            imageUrl: originalUrl,
            imageBuilder: (context, imageProvider) => Container(
              decoration: BoxDecoration(
                image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
              ),
              foregroundDecoration: BoxDecoration(gradient: gradient),
            ),
            placeholder: (_, _) => _shimmerLoading(),
            errorWidget: (context, url, error) =>
                errorWidget ?? _coverPlaceholder(),
          );
        }
        return errorWidget ?? _coverPlaceholder();
      },
    );
  }

  Widget _buildNetworkImage(String scaledUrl, String originalUrl) {
    return Image.network(
      scaledUrl,
      fit: BoxFit.cover,
      height: height,
      width: width,
      cacheHeight: height?.round(),
      cacheWidth: width?.round(),
      loadingBuilder: (_, child, loadingProgress) =>
          loadingProgress == null ? child : _shimmerLoading(),
      errorBuilder: (context, error, stackTrace) {
        // If scaled image fails, try original
        if (scaledUrl != originalUrl) {
          return Image.network(
            originalUrl,
            fit: BoxFit.cover,
            height: height,
            width: width,
            cacheHeight: height?.round(),
            cacheWidth: width?.round(),
            loadingBuilder: (_, child, loadingProgress) =>
                loadingProgress == null ? child : _shimmerLoading(),
            errorBuilder: (context, error, stackTrace) =>
                errorWidget ?? _coverPlaceholder(),
          );
        }
        return errorWidget ?? _coverPlaceholder();
      },
    );
  }

  Widget _coverPlaceholder() =>
      CoverPlaceholder(height: height, width: width, gradient: gradient);

  Widget _shimmerLoading() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final baseColor = isDark
            ? ColorConstants.greyIsTheNewGrey
            : ColorConstants.lightGrey;
        final backgroundColor = isDark
            ? ColorConstants.onyx
            : ColorConstants.lightCard;

        return Shimmer.fromColors(
          period: const Duration(seconds: 1),
          baseColor: baseColor,
          highlightColor: backgroundColor,
          child: Container(
            color: backgroundColor,
            height: height,
            width: width,
          ),
        );
      },
    );
  }
}

/// Portada de reemplazo cuando el contenido no trae imagen o no carga
/// (antes era una foto negra): degradado suave y un ícono centrado.
class CoverPlaceholder extends StatelessWidget {
  const CoverPlaceholder({
    super.key,
    this.height,
    this.width,
    this.gradient,
    this.dark,
  });

  final double? height, width;
  final Gradient? gradient;

  /// Fuerza los tonos oscuros (p. ej. bajo un título blanco); `null` = tema.
  final bool? dark;

  @override
  Widget build(BuildContext context) {
    final isDark = dark ?? Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark
        ? ColorConstants.white
        : ColorConstants.lightOnSurface;
    final sides = [height, width].whereType<double>();
    final iconSize = sides.isEmpty
        ? 32.0
        : (sides.reduce((a, b) => a < b ? a : b) * 0.35).clamp(16.0, 48.0);
    return Container(
      key: const ValueKey('network_image_placeholder'),
      height: height,
      width: width,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [ColorConstants.softGrey, ColorConstants.onyx]
              : const [ColorConstants.lightCard, ColorConstants.lightGrey],
        ),
      ),
      foregroundDecoration: BoxDecoration(gradient: gradient),
      child: Center(
        child: Icon(
          Icons.self_improvement,
          size: iconSize,
          color: iconColor.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
