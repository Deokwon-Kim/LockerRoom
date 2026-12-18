import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';

class DakkuStickerItemWidget extends StatelessWidget {
  final DakkuLayer layer;

  const DakkuStickerItemWidget({super.key, required this.layer});

  @override
  Widget build(BuildContext context) {
    final preset = DakkuStickerCatalog.findById(layer.presetId);
    if (preset == null) {
      return const SizedBox.shrink();
    }

    switch (layer.type) {
      case DakkuLayerType.quote:
        return _buildQuoteSticker(preset);
      case DakkuLayerType.food:
        return _buildFoodSticker(preset);
      case DakkuLayerType.tape:
        return _buildTapeSticker(preset);
    }
  }

  Widget _buildQuoteSticker(DakkuPresetItem preset) {
    final text = layer.customText ?? preset.label;
    final primary = Color(preset.primaryColorValue);
    switch (preset.quoteShape) {
      case DakkuQuoteShape.heart:
      case DakkuQuoteShape.redPill:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: primary,
            borderRadius: BorderRadius.circular(
              preset.quoteShape == DakkuQuoteShape.heart ? 14 : 18,
            ),
            border: Border.all(color: const Color(0xFF1E293B), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1.15,
              fontFamily: 'Pretendard',
            ),
          ),
        );
      case DakkuQuoteShape.oval:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF1E293B), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              height: 1.15,
              fontFamily: 'Pretendard',
            ),
          ),
        );
      case DakkuQuoteShape.rect:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFF1E293B), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              height: 1.15,
              fontFamily: 'Pretendard',
            ),
          ),
        );
    }
  }

  Widget _buildFoodSticker(DakkuPresetItem preset) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF141B2D).withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (preset.emoji != null) ...[
            Text(preset.emoji!, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
          ],
          Text(
            layer.customText ?? preset.label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
              fontFamily: 'Pretendard',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTapeSticker(DakkuPresetItem preset) {
    final c1 = Color(preset.primaryColorValue);
    final c2 = Color(preset.secondaryColorValue);
    return Container(
      width: 82,
      height: 19,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c1, c2, c1, c2, c1],
          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
        ),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          preset.label,
          style: const TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class DakkuCanvasOverlay extends StatelessWidget {
  final List<DakkuLayer> layers;
  final bool interactive;
  final String? selectedLayerId;
  final ValueChanged<String?>? onSelectLayer;
  final ValueChanged<DakkuLayer>? onUpdateLayer;
  final ValueChanged<String>? onDeleteLayer;

  const DakkuCanvasOverlay({
    super.key,
    required this.layers,
    this.interactive = false,
    this.selectedLayerId,
    this.onSelectLayer,
    this.onUpdateLayer,
    this.onDeleteLayer,
  });

  @override
  Widget build(BuildContext context) {
    if (layers.isEmpty) return const SizedBox.shrink();

    final sorted = [...layers]..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: sorted.map((layer) {
            final isSelected = interactive && layer.id == selectedLayerId;
            final cx = (layer.nx.clamp(0.06, 0.94)) * w;
            final cy = (layer.ny.clamp(0.06, 0.94)) * h;

            Widget child = Transform.rotate(
              angle: layer.rotation,
              child: Transform.scale(
                scale: layer.scale,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Container(
                        padding: isSelected
                            ? const EdgeInsets.all(3)
                            : EdgeInsets.zero,
                        decoration: isSelected
                            ? BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFFC8102E),
                                  width: 1.4,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.white.withValues(alpha: 0.18),
                              )
                            : null,
                        child: DakkuStickerItemWidget(layer: layer),
                      ),
                    ),
                    if (isSelected && onDeleteLayer != null)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onDeleteLayer!(layer.id),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: const Color(0xFF141B2D),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );

            if (interactive) {
              child = GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => onSelectLayer?.call(layer.id),
                onPanUpdate: (details) {
                  if (w <= 0 || h <= 0) return;
                  final nextNx = (layer.nx + details.delta.dx / w).clamp(
                    0.06,
                    0.94,
                  );
                  final nextNy = (layer.ny + details.delta.dy / h).clamp(
                    0.06,
                    0.94,
                  );
                  onUpdateLayer?.call(layer.copyWith(nx: nextNx, ny: nextNy));
                },
                child: child,
              );
            }

            return Positioned(
              left: cx - 65,
              top: cy - 32,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 130, minHeight: 64),
                child: Align(alignment: Alignment.center, child: child),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
