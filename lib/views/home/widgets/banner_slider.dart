import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/config/brand_config.dart';

class BannerSlider extends StatefulWidget {
  final BrandConfig brand;

  const BannerSlider({super.key, required this.brand});

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  static const _autoSlideInterval = Duration(seconds: 4);
  static const _slideDuration = Duration(milliseconds: 550);

  PageController? _pageController;
  double _lastViewportFraction = -1;
  Timer? _autoSlideTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(covariant BannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = widget.brand.effectiveBannerImages.length;
    if (count == 0) {
      _currentIndex = 0;
      _autoSlideTimer?.cancel();
    } else if (_currentIndex >= count) {
      _currentIndex = 0;
    }
    if (count > 1 && (_autoSlideTimer == null || !_autoSlideTimer!.isActive)) {
      _startAutoSlide();
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(_autoSlideInterval, (_) {
      if (!mounted) return;
      final controller = _pageController;
      if (controller == null || !controller.hasClients) return;
      final slidesCount = widget.brand.effectiveBannerImages.length;
      if (slidesCount <= 1) return;

      final nextIndex = (_currentIndex + 1) % slidesCount;
      controller.animateToPage(
        nextIndex,
        duration: _slideDuration,
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _syncController(double viewportFraction, int slideCount) {
    if (slideCount == 0) return;
    final clampedIndex = _currentIndex.clamp(0, slideCount - 1);
    if ((viewportFraction - _lastViewportFraction).abs() < 0.01 &&
        _pageController != null) {
      return;
    }
    _lastViewportFraction = viewportFraction;
    final oldController = _pageController;
    _pageController = PageController(
      initialPage: clampedIndex,
      viewportFraction: viewportFraction,
    );
    if (oldController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldController.dispose();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = widget.brand;
    final images = brand.effectiveBannerImages;
    if (images.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final availableWidth = constraints.hasBoundedWidth &&
                constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : viewportWidth;
        final maxContainerWidth = math.min(availableWidth, 1280.0);
        const gap = 14.0;

        final double cardSize;
        if (maxContainerWidth < 520) {
          cardSize = (maxContainerWidth * 0.78).clamp(210.0, 290.0).toDouble();
        } else if (maxContainerWidth < 900) {
          cardSize = 260.0;
        } else {
          cardSize = 280.0;
        }

        if (images.length == 1) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: SizedBox(
                width: cardSize,
                height: cardSize,
                child: _SquareBannerImageCard(
                  imageUrl: images.first,
                  primaryColor: brand.primaryColor,
                  isActive: true,
                ),
              ),
            ),
          );
        }

        final viewportFraction = ((cardSize + gap) / maxContainerWidth)
            .clamp(0.24, 1.0)
            .toDouble();
        _syncController(viewportFraction, images.length);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: maxContainerWidth,
                height: cardSize + 10,
                child: PageView.builder(
                  controller: _pageController,
                  padEnds: maxContainerWidth < 520,
                  itemCount: images.length,
                  onPageChanged: (index) {
                    if (_currentIndex != index) {
                      setState(() => _currentIndex = index);
                    }
                    _startAutoSlide();
                  },
                  itemBuilder: (context, index) {
                    return Align(
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: gap / 2,
                          vertical: 4,
                        ),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: _SquareBannerImageCard(
                            imageUrl: images[index],
                            primaryColor: brand.primaryColor,
                            isActive: index == _currentIndex,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (index) {
                  final isActive = index == _currentIndex;
                  return GestureDetector(
                    onTap: () {
                      _pageController?.animateToPage(
                        index,
                        duration: _slideDuration,
                        curve: Curves.easeInOutCubic,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 7,
                      width: isActive ? 22 : 7,
                      decoration: BoxDecoration(
                        color: isActive
                            ? brand.primaryColor
                            : brand.primaryColor.withAlpha(65),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SquareBannerImageCard extends StatelessWidget {
  final String imageUrl;
  final Color primaryColor;
  final bool isActive;

  const _SquareBannerImageCard({
    required this.imageUrl,
    required this.primaryColor,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      duration: const Duration(milliseconds: 250),
      scale: isActive ? 1.0 : 0.96,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: primaryColor.withAlpha(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(isActive ? 45 : 22),
              blurRadius: isActive ? 14 : 8,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded || frame != null) {
                return child;
              }
              return ColoredBox(
                color: primaryColor.withAlpha(35),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primaryColor,
                    ),
                  ),
                ),
              );
            },
            errorBuilder: (_, __, ___) => ColoredBox(
              color: primaryColor.withAlpha(25),
              child: Icon(
                Icons.broken_image_outlined,
                color: primaryColor.withAlpha(150),
                size: 36,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
