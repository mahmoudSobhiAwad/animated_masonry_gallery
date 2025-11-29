/// animated_masonry_gallery.dart
/// A beautiful animated masonry gallery widget for Flutter
/// 
/// Installation:
/// Add to pubspec.yaml:
/// dependencies:
///   animated_masonry_gallery: ^1.0.0
/// 
/// Usage:
/// ```dart
/// AnimatedMasonryGallery(
///   items: [
///     MasonryGalleryItem(
///       id: '1',
///       imageUrl: 'https://example.com/image.jpg',
///       name: 'Product Name',
///       height: 600,
///     ),
///   ],
///   onItemTap: (item) => print('Tapped: ${item.name}'),
/// )
/// ```
library;


import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;
// ============================================================================
// MODELS
// ============================================================================

/// Model for masonry gallery items
class MasonryGalleryItem {
  /// Unique identifier for the item
  final String id;

  /// Image URL (network)
  final String imageUrl;

  /// Display name shown at the bottom of the card
  final String name;

  /// Original height of the image (used for masonry layout calculation)
  final double height;

  /// Optional description
  final String? description;

  /// Optional price text
  final String? price;

  /// Any additional custom data
  final dynamic data;

  const MasonryGalleryItem({
    required this.id,
    required this.imageUrl,
    required this.name,
    required this.height,
    this.description,
    this.price,
    this.data,
  });

  /// Create from JSON
  factory MasonryGalleryItem.fromJson(Map<String, dynamic> json) {
    return MasonryGalleryItem(
      id: json['id']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      height: (json['height'] as num?)?.toDouble() ?? 600,
      description: json['description']?.toString(),
      price: json['price']?.toString(),
      data: json['data'],
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'imageUrl': imageUrl,
      'name': name,
      'height': height,
      if (description != null) 'description': description,
      if (price != null) 'price': price,
      if (data != null) 'data': data,
    };
  }
}

/// Animation direction enum
enum AnimationDirection {
  top,
  bottom,
  left,
  right,
  center,
  random,
}

// ============================================================================
// MAIN WIDGET
// ============================================================================

/// Animated Masonry Gallery Widget
class AnimatedMasonryGallery extends StatefulWidget {
  /// List of gallery items to display
  final List<MasonryGalleryItem> items;

  /// Animation direction for initial entrance
  final AnimationDirection animateFrom;

  /// Enable scale animation on hover
  final bool scaleOnHover;

  /// Scale factor when hovering (e.g., 0.95 = shrink to 95%)
  final double hoverScale;

  /// Enable blur-to-focus animation on entrance
  final bool blurToFocus;

  /// Enable color shift overlay on hover
  final bool colorShiftOnHover;

  /// Duration of entrance animation
  final Duration animationDuration;

  /// Delay between each item animation (stagger effect)
  final Duration staggerDelay;

  /// Padding around the gallery
  final EdgeInsets? padding;

  /// Callback when an item is tapped
  final Function(MasonryGalleryItem)? onItemTap;

  /// Border radius for cards
  final double borderRadius;

  /// Gap between cards
  final double gap;

  /// Shadow color for cards
  final Color shadowColor;

  /// Shadow blur radius
  final double shadowBlur;

  /// Shadow spread radius
  final double shadowSpread;

  /// Shadow offset
  final Offset shadowOffset;

  /// Text style for item name
  final TextStyle? nameTextStyle;

  /// Text style for item price
  final TextStyle? priceTextStyle;

  /// Gradient colors for bottom overlay
  final List<Color>? overlayGradientColors;

  /// Height of the bottom name overlay
  final double overlayHeight;

  /// Custom placeholder widget while loading
  final Widget? placeholder;

  /// Custom error widget
  final Widget? errorWidget;

  const AnimatedMasonryGallery({
    super.key,
    required this.items,
    this.animateFrom = AnimationDirection.bottom,
    this.scaleOnHover = true,
    this.hoverScale = 0.95,
    this.blurToFocus = true,
    this.colorShiftOnHover = false,
    this.animationDuration = const Duration(milliseconds: 800),
    this.staggerDelay = const Duration(milliseconds: 50),
    this.padding,
    this.onItemTap,
    this.borderRadius = 12.0,
    this.gap = 12.0,
    this.shadowColor = Colors.black26,
    this.shadowBlur = 20.0,
    this.shadowSpread = 0.0,
    this.shadowOffset = const Offset(0, 4),
    this.nameTextStyle,
    this.priceTextStyle,
    this.overlayGradientColors,
    this.overlayHeight = 80.0,
    this.placeholder,
    this.errorWidget,
  });

  @override
  State<AnimatedMasonryGallery> createState() => _AnimatedMasonryGalleryState();
}

class _AnimatedMasonryGalleryState extends State<AnimatedMasonryGallery>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _opacityAnimations;
  late List<Animation<Offset>> _positionAnimations;
  late List<Animation<double>> _blurAnimations;

  bool _mounted = false;
  Map<String, _GridPosition> _gridPositions = {};
  int _columns = 3;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  @override
  void didUpdateWidget(AnimatedMasonryGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items != oldWidget.items) {
      _disposeAnimations();
      _initAnimations();
      _mounted = false;
      setState(() {});
    }
  }

  void _initAnimations() {
    _controllers = List.generate(
      widget.items.length,
      (index) => AnimationController(
        vsync: this,
        duration: widget.animationDuration,
      ),
    );

    _opacityAnimations = _controllers
        .map((c) => Tween<double>(begin: 0.0, end: 1.0)
            .animate(CurvedAnimation(parent: c, curve: Curves.easeOut)))
        .toList();

    _positionAnimations = _controllers
        .map((c) => Tween<Offset>(begin: const Offset(0, 100), end: Offset.zero)
            .animate(CurvedAnimation(parent: c, curve: Curves.easeOut)))
        .toList();

    _blurAnimations = _controllers
        .map((c) => Tween<double>(begin: 10.0, end: 0.0)
            .animate(CurvedAnimation(parent: c, curve: Curves.easeOut)))
        .toList();
  }

  void _disposeAnimations() {
    for (var controller in _controllers) {
      controller.dispose();
    }
  }

  @override
  void dispose() {
    _disposeAnimations();
    super.dispose();
  }

  int _getColumns(double width) {
    if (width >= 1500) return 5;
    if (width >= 1000) return 4;
    if (width >= 600) return 3;
    if (width >= 400) return 2;
    return 1;
  }

  Map<String, _GridPosition> _calculateGrid(double width) {
    final columns = _getColumns(width);
    final colHeights = List<double>.filled(columns, 0);
    final columnWidth = (width - widget.gap * (columns - 1)) / columns;
    final positions = <String, _GridPosition>{};

    for (var item in widget.items) {
      final col = colHeights.indexOf(colHeights.reduce(math.min));
      final x = (columnWidth + widget.gap) * col;
      final height = item.height / 2;
      final y = colHeights[col];

      colHeights[col] += height + widget.gap;

      positions[item.id] = _GridPosition(x: x, y: y, w: columnWidth, h: height);
    }

    return positions;
  }

  void _startAnimations() {
    if (_mounted) return;
    _mounted = true;

    for (int i = 0; i < _controllers.length; i++) {
      Future.delayed(widget.staggerDelay * i, () {
        if (mounted) _controllers[i].forward();
      });
    }
  }

  Offset _getInitialPosition(_GridPosition pos, Size screenSize) {
    switch (widget.animateFrom) {
      case AnimationDirection.top:
        return const Offset(0, -200);
      case AnimationDirection.bottom:
        return const Offset(0, 100);
      case AnimationDirection.left:
        return const Offset(-200, 0);
      case AnimationDirection.right:
        return const Offset(200, 0);
      case AnimationDirection.center:
        return Offset(
          (screenSize.width / 2 - pos.w / 2) - pos.x,
          (screenSize.height / 2 - pos.h / 2) - pos.y,
        );
      case AnimationDirection.random:
        final dirs = [
          const Offset(0, -200),
          const Offset(0, 200),
          const Offset(-200, 0),
          const Offset(200, 0),
        ];
        return dirs[math.Random().nextInt(dirs.length)];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: widget.padding ?? EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final newColumns = _getColumns(width);

          if (newColumns != _columns || _gridPositions.isEmpty) {
            _columns = newColumns;
            _gridPositions = _calculateGrid(width);
            WidgetsBinding.instance.addPostFrameCallback((_) => _startAnimations());
          }

          final totalHeight = _gridPositions.values.isEmpty
              ? 0.0
              : _gridPositions.values.map((p) => p.y + p.h).reduce(math.max);

          return SizedBox(
            width: width,
            height: totalHeight,
            child: Stack(
              children: widget.items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final pos = _gridPositions[item.id];

                if (pos == null) return const SizedBox.shrink();

                return _MasonryCard(
                  item: item,
                  position: pos,
                  opacityAnimation: _opacityAnimations[index],
                  positionAnimation: _positionAnimations[index],
                  blurAnimation: _blurAnimations[index],
                  initialOffset: _getInitialPosition(pos, MediaQuery.of(context).size),
                  config: _MasonryConfig(
                    scaleOnHover: widget.scaleOnHover,
                    hoverScale: widget.hoverScale,
                    blurToFocus: widget.blurToFocus,
                    colorShiftOnHover: widget.colorShiftOnHover,
                    borderRadius: widget.borderRadius,
                    shadowColor: widget.shadowColor,
                    shadowBlur: widget.shadowBlur,
                    shadowSpread: widget.shadowSpread,
                    shadowOffset: widget.shadowOffset,
                    nameTextStyle: widget.nameTextStyle,
                    priceTextStyle: widget.priceTextStyle,
                    overlayGradientColors: widget.overlayGradientColors,
                    overlayHeight: widget.overlayHeight,
                    placeholder: widget.placeholder,
                    errorWidget: widget.errorWidget,
                  ),
                  onTap: widget.onItemTap,
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// INTERNAL CLASSES
// ============================================================================

class _GridPosition {
  final double x, y, w, h;
  _GridPosition({required this.x, required this.y, required this.w, required this.h});
}

class _MasonryConfig {
  final bool scaleOnHover;
  final double hoverScale;
  final bool blurToFocus;
  final bool colorShiftOnHover;
  final double borderRadius;
  final Color shadowColor;
  final double shadowBlur;
  final double shadowSpread;
  final Offset shadowOffset;
  final TextStyle? nameTextStyle;
  final TextStyle? priceTextStyle;
  final List<Color>? overlayGradientColors;
  final double overlayHeight;
  final Widget? placeholder;
  final Widget? errorWidget;

  _MasonryConfig({
    required this.scaleOnHover,
    required this.hoverScale,
    required this.blurToFocus,
    required this.colorShiftOnHover,
    required this.borderRadius,
    required this.shadowColor,
    required this.shadowBlur,
    required this.shadowSpread,
    required this.shadowOffset,
    this.nameTextStyle,
    this.priceTextStyle,
    this.overlayGradientColors,
    required this.overlayHeight,
    this.placeholder,
    this.errorWidget,
  });
}

class _MasonryCard extends StatefulWidget {
  final MasonryGalleryItem item;
  final _GridPosition position;
  final Animation<double> opacityAnimation;
  final Animation<Offset> positionAnimation;
  final Animation<double> blurAnimation;
  final Offset initialOffset;
  final _MasonryConfig config;
  final Function(MasonryGalleryItem)? onTap;

  const _MasonryCard({
    required this.item,
    required this.position,
    required this.opacityAnimation,
    required this.positionAnimation,
    required this.blurAnimation,
    required this.initialOffset,
    required this.config,
    this.onTap,
  });

  @override
  State<_MasonryCard> createState() => _MasonryCardState();
}

class _MasonryCardState extends State<_MasonryCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _hoverController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _colorOverlayAnimation;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.config.hoverScale,
    ).animate(CurvedAnimation(parent: _hoverController, curve: Curves.easeOut));

    _colorOverlayAnimation = Tween<double>(begin: 0.0, end: 0.3)
        .animate(CurvedAnimation(parent: _hoverController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  void _onHover(bool hovering) {
    if (!mounted) return;
    if (widget.config.scaleOnHover) {
      hovering ? _hoverController.forward() : _hoverController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.opacityAnimation,
        widget.positionAnimation,
        widget.blurAnimation,
      ]),
      builder: (context, _) {
        return Positioned(
          left: widget.position.x,
          top: widget.position.y,
          child: Transform.translate(
            offset: widget.positionAnimation.value,
            child: Opacity(
              opacity: widget.opacityAnimation.value,
              child: MouseRegion(
                onEnter: (_) => _onHover(true),
                onExit: (_) => _onHover(false),
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => widget.onTap?.call(widget.item),
                  child: AnimatedBuilder(
                    animation: _scaleAnimation,
                    builder: (context, _) {
                      final content = _buildCard();
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: widget.config.blurToFocus &&
                                widget.blurAnimation.value > 0
                            ? ImageFiltered(
                                imageFilter: ImageFilter.blur(
                                  sigmaX: widget.blurAnimation.value,
                                  sigmaY: widget.blurAnimation.value,
                                ),
                                child: content,
                              )
                            : content,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard() {
    return Container(
      width: widget.position.w,
      height: widget.position.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.config.borderRadius),
        boxShadow: [
          BoxShadow(
            color: widget.config.shadowColor,
            blurRadius: widget.config.shadowBlur,
            spreadRadius: widget.config.shadowSpread,
            offset: widget.config.shadowOffset,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.config.borderRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Image
            Image.network(
              widget.item.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return widget.config.placeholder ??
                    Container(
                      color: Colors.grey[200],
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
              },
              errorBuilder: (context, error, stackTrace) {
                return widget.config.errorWidget ??
                    Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.broken_image, color: Colors.grey, size: 50),
                      ),
                    );
              },
            ),

            // Color overlay on hover
            if (widget.config.colorShiftOnHover)
              AnimatedBuilder(
                animation: _colorOverlayAnimation,
                builder: (context, _) {
                  return Opacity(
                    opacity: _colorOverlayAnimation.value,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFFff0096).withValues(alpha:0.5),
                            const Color(0xFF0096ff).withValues(alpha:0.5),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

            // Bottom gradient overlay with name
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: widget.config.overlayHeight,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: widget.config.overlayGradientColors ??
                        [
                          Colors.black.withValues(alpha:0.8),
                          Colors.black.withValues(alpha:0.6),
                          Colors.black.withValues(alpha:0.3),
                          Colors.transparent,
                        ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.name,
                      style: widget.config.nameTextStyle ??
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            shadows: [
                              Shadow(
                                color: Colors.black38,
                                blurRadius: 4,
                              ),
                            ],
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.item.price != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.item.price!,
                        style: widget.config.priceTextStyle ??
                            TextStyle(
                              color: Colors.white.withValues(alpha:0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}