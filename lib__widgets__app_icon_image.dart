import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class AppIconImage extends StatelessWidget {
  final String? localAsset;
  final String? remoteUrl;
  final IconData fallbackIcon;
  final Color fallbackColor;
  final double size;

  const AppIconImage({
    super.key,
    this.localAsset,
    this.remoteUrl,
    this.fallbackIcon = Icons.school_rounded,
    this.fallbackColor = const Color(0xFF4F46E5),
    this.size = 64,
  });

  bool _isSafeHttpsUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    if (localAsset != null && localAsset!.isNotEmpty) {
      return Image.asset(
        localAsset!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _fallbackWidget(),
      );
    }

    if (_isSafeHttpsUrl(remoteUrl)) {
      return CachedNetworkImage(
        imageUrl: remoteUrl!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholder: (_, __) => _fallbackWidget(dimmed: true),
        errorWidget: (_, __, ___) => _fallbackWidget(),
      );
    }

    return _fallbackWidget();
  }

  Widget _fallbackWidget({bool dimmed = false}) {
    return Container(
      width: size * 0.78,
      height: size * 0.78,
      decoration: BoxDecoration(
        color: fallbackColor.withValues(alpha: dimmed ? 0.08 : 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        fallbackIcon,
        size: size * 0.44,
        color: fallbackColor,
      ),
    );
  }
}
