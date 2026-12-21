import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/services/navigation_service.dart' show navigatorKey;

/// Shared ultra-transparent Liquid Glass container matching the app's tab bars.
/// No gradients: translucent solid tint + backdrop blur + subtle rim border + soft shadow.
class LiquidGlassSurface extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double? height;
  final double? width;
  final bool dense;
  final bool photoMode;
  final double? blurSigma;
  final BoxBorder? border;

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 999,
    this.padding,
    this.height,
    this.width,
    this.dense = false,
    this.photoMode = false,
    this.blurSigma,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final Color bg;
    final Color rimColor;
    final Color shadowColor;
    final double sigma = blurSigma ?? (photoMode ? 12 : (dense ? 12 : 10));

    if (photoMode) {
      bg = const Color(0xFF0F172A).withValues(alpha: 0.30);
      rimColor = WHITE.withValues(alpha: 0.38);
      shadowColor = Colors.black.withValues(alpha: 0.24);
    } else if (dense) {
      bg = isDark
          ? const Color(0xFF1A1A1A).withValues(alpha: 0.28)
          : WHITE.withValues(alpha: 0.28);
      rimColor = WHITE.withValues(alpha: isDark ? 0.32 : 0.80);
      shadowColor = const Color(0xFF0F172A).withValues(
        alpha: isDark ? 0.42 : 0.12,
      );
    } else {
      // Exact tab-bar ultra-transparent level
      bg = isDark
          ? const Color(0xFF1A1A1A).withValues(alpha: 0.10)
          : WHITE.withValues(alpha: 0.08);
      rimColor = WHITE.withValues(alpha: isDark ? 0.26 : 0.65);
      shadowColor = const Color(0xFF0F172A).withValues(
        alpha: isDark ? 0.42 : 0.12,
      );
    }

    return RepaintBoundary(
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(borderRadius),
                border: border ?? Border.all(color: rimColor, width: 1.0),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular Liquid Glass icon button (for composer '+', overlay close/share, FAB).
class LiquidGlassCircleButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double size;
  final bool photoMode;
  final bool dense;

  const LiquidGlassCircleButton({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 42,
    this.photoMode = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: LiquidGlassSurface(
        width: size,
        height: size,
        borderRadius: 999,
        photoMode: photoMode,
        dense: dense,
        child: Center(child: child),
      ),
    );
  }
}

/// Sliding Liquid Glass segmented filter bar with elastic pill indicator.
class LiquidGlassSegmentBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final double height;
  final EdgeInsetsGeometry margin;

  const LiquidGlassSegmentBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.height = 44,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final activeText = isDark ? WHITE : const Color(0xFF111827);
    final inactiveText =
        isDark ? WHITE.withValues(alpha: 0.65) : const Color(0xFF64748B);

    return Padding(
      padding: margin,
      child: LiquidGlassSurface(
        height: height,
        padding: const EdgeInsets.all(4),
        borderRadius: 999,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / labels.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  left: slotWidth * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: slotWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: isDark
                          ? WHITE.withValues(alpha: 0.14)
                          : WHITE.withValues(alpha: 0.34),
                      border: Border.all(
                        color: WHITE.withValues(alpha: isDark ? 0.34 : 0.90),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(
                            alpha: isDark ? 0.24 : 0.07,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: List.generate(labels.length, (i) {
                    final isSelected = i == selectedIndex;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onChanged(i);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected ? activeText : inactiveText,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

enum LiquidGlassToastType { info, success, warning, error }

/// Lightweight floating Liquid Glass capsule toast overlay.
class LiquidGlassToast {
  static OverlayEntry? _currentEntry;
  static Timer? _timer;

  static void show(
    BuildContext context,
    String message, {
    String? description,
    LiquidGlassToastType type = LiquidGlassToastType.info,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    _timer?.cancel();
    _currentEntry?.remove();
    _currentEntry = null;

    OverlayState? overlay;
    if (context.mounted) {
      overlay = Overlay.maybeOf(context, rootOverlay: true);
    }
    overlay ??= navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    final entry = OverlayEntry(
      builder: (_) => _LiquidGlassToastOverlay(
        message: message,
        description: description,
        type: type,
      ),
    );
    _currentEntry = entry;
    overlay.insert(entry);

    _timer = Timer(duration, () {
      if (_currentEntry == entry) {
        entry.remove();
        _currentEntry = null;
      }
    });
  }
}

class _LiquidGlassToastOverlay extends StatefulWidget {
  final String message;
  final String? description;
  final LiquidGlassToastType type;

  const _LiquidGlassToastOverlay({
    required this.message,
    this.description,
    required this.type,
  });

  @override
  State<_LiquidGlassToastOverlay> createState() =>
      _LiquidGlassToastOverlayState();
}

class _LiquidGlassToastOverlayState extends State<_LiquidGlassToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + 14;
    final isDark = context.isDarkMode;
    final dotColor = switch (widget.type) {
      LiquidGlassToastType.success => const Color(0xFF10B981),
      LiquidGlassToastType.warning => const Color(0xFFF59E0B),
      LiquidGlassToastType.error => const Color(0xFFEF4444),
      LiquidGlassToastType.info => const Color(0xFF3B82F6),
    };
    final hasDesc =
        widget.description != null && widget.description!.trim().isNotEmpty;

    return Positioned(
      top: topPad,
      left: 24,
      right: 24,
      child: IgnorePointer(
        child: Center(
          child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _opacity,
              child: Material(
                color: Colors.transparent,
                child: LiquidGlassSurface(
                  dense: true,
                  borderRadius: hasDesc ? 22 : 999,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: hasDesc ? 10 : 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: hasDesc
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: hasDesc ? 5 : 0),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: hasDesc
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.message,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? WHITE
                                          : const Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.description!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? WHITE.withValues(alpha: 0.72)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                widget.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? WHITE
                                      : const Color(0xFF111827),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
