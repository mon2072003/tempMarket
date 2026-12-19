import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../core/config/brand_config.dart';
import '../../../core/localization/app_localizations.dart';

class BannerSlider extends StatelessWidget {
  final BrandConfig brand;

  const BannerSlider({super.key, required this.brand});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final availableWidth = constraints.hasBoundedWidth &&
                constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : viewportWidth;
        final width = math.max(0.0, math.min(availableWidth, 1100.0));
        final compact = width < 520;
        final horizontalMargin = compact ? 16.0 : 0.0;
        final bannerWidth = (width - horizontalMargin * 2)
            .clamp(0.0, 1100.0)
            .toDouble();
        final height = (bannerWidth * 0.30).clamp(142.0, 210.0).toDouble();
        final horizontalPadding = compact ? 16.0 : (width < 800 ? 20.0 : 28.0);
        final titleSize = compact ? 18.0 : (width < 800 ? 21.0 : 24.0);

        return Container(
          width: bannerWidth,
          height: height,
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 16 : 20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [brand.primaryColor, brand.secondaryColor],
            ),
            boxShadow: [
              BoxShadow(
                color: brand.primaryColor.withAlpha(80),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(compact ? 16 : 20),
            child: Stack(
              children: [
                if (brand.bannerImageUrl.trim().isNotEmpty)
                  Positioned.fill(
                    child: Image.network(
                      brand.bannerImageUrl.trim(),
                      width: bannerWidth,
                      height: height,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.medium,
                      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                        if (wasSynchronouslyLoaded || frame != null) return child;
                        return ColoredBox(
                          color: brand.primaryColor.withAlpha(80),
                          child: const Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                      errorBuilder: (_, __, ___) => const SizedBox.expand(),
                    ),
                  ),
                if (brand.bannerImageUrl.trim().isNotEmpty)
                  Positioned.fill(
                    child: ColoredBox(
                      color: brand.primaryColor.withAlpha(150),
                    ),
                  ),
                Positioned(
                  right: -25,
                  top: -25,
                  child: _circle(compact ? 90 : 120, Colors.white.withAlpha(25)),
                ),
                Positioned(
                  left: 20,
                  bottom: -35,
                  child: _circle(compact ? 110 : 140, Colors.white.withAlpha(20)),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: compact ? 14 : 18,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: width * 0.78),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _badge(loc),
                            SizedBox(height: compact ? 6 : 10),
                            Text(
                              loc.isArabic ? brand.brandNameAr : brand.brandNameEn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: titleSize,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              loc.isArabic ? brand.sloganAr : brand.sloganEn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withAlpha(220),
                                fontSize: compact ? 11 : 12,
                              ),
                            ),
                            SizedBox(height: compact ? 6 : 10),
                            Container(
                              constraints: BoxConstraints(maxWidth: width * 0.72),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                loc.isArabic
                                    ? 'رموز الخصم متاحة عند الدفع'
                                    : 'Promo codes at checkout',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  Widget _badge(AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(40),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(60)),
      ),
      child: Text(
        loc.isArabic
            ? 'اكتشف العروض و المنتجات الجديدة'
            : 'Discover offers and new arrivals',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
