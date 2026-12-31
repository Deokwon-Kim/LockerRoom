import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 야구네컷 감성 색감 필터 6종
enum FourCutColorFilter {
  original('원본'),
  cleanBright('클린 브라이트'),
  analogFilm('35mm 필름'),
  peachWarm('피치 웜'),
  coolSoda('쿨 소다'),
  softMono('소프트 흑백');

  final String label;
  const FourCutColorFilter(this.label);

  static const List<double> _identity = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  List<double> get _targetMatrix => switch (this) {
    FourCutColorFilter.original => _identity,
    FourCutColorFilter.cleanBright => const <double>[
      1.07, 0.02, 0.02, 0, 12, //
      0.02, 1.07, 0.02, 0, 12, //
      0.02, 0.02, 1.08, 0, 14, //
      0, 0, 0, 1, 0, //
    ],
    FourCutColorFilter.analogFilm => const <double>[
      1.04, 0.05, 0.00, 0, 10, //
      0.02, 0.98, 0.02, 0, 8, //
      0.00, 0.04, 0.88, 0, 12, //
      0, 0, 0, 1, 0, //
    ],
    FourCutColorFilter.peachWarm => const <double>[
      1.10, 0.06, 0.02, 0, 12, //
      0.02, 1.01, 0.02, 0, 6, //
      0.00, 0.02, 0.94, 0, 8, //
      0, 0, 0, 1, 0, //
    ],
    FourCutColorFilter.coolSoda => const <double>[
      0.96, 0.02, 0.04, 0, 4, //
      0.02, 1.03, 0.05, 0, 8, //
      0.02, 0.06, 1.12, 0, 14, //
      0, 0, 0, 1, 0, //
    ],
    FourCutColorFilter.softMono => const <double>[
      0.34, 0.56, 0.14, 0, 8, //
      0.34, 0.56, 0.14, 0, 8, //
      0.34, 0.56, 0.14, 0, 10, //
      0, 0, 0, 1, 0, //
    ],
  };

  ColorFilter? buildColorFilter(double intensity) {
    final t = intensity.clamp(0.0, 1.0);
    if (this == FourCutColorFilter.original || t <= 0.001) return null;
    final target = _targetMatrix;
    final blended = List<double>.generate(
      20,
      (i) => _identity[i] + (target[i] - _identity[i]) * t,
    );
    return ColorFilter.matrix(blended);
  }
}

/// 컷별 구도(확대/위치) 및 개별 필터 상태
class FourCutSlotEdit {
  final double scale;
  final double nx; // -1.0 ~ 1.0 (컷 폭의 50% 기준 정규화 오프셋)
  final double ny; // -1.0 ~ 1.0 (컷 높이의 50% 기준 정규화 오프셋)
  final FourCutColorFilter? customFilter;
  final double? customIntensity;

  const FourCutSlotEdit({
    this.scale = 1.0,
    this.nx = 0.0,
    this.ny = 0.0,
    this.customFilter,
    this.customIntensity,
  });

  bool get hasCrop =>
      scale > 1.01 || nx.abs() > 0.01 || ny.abs() > 0.01;

  FourCutSlotEdit copyWith({
    double? scale,
    double? nx,
    double? ny,
    FourCutColorFilter? customFilter,
    bool clearCustomFilter = false,
    double? customIntensity,
  }) {
    return FourCutSlotEdit(
      scale: scale ?? this.scale,
      nx: nx ?? this.nx,
      ny: ny ?? this.ny,
      customFilter: clearCustomFilter
          ? null
          : (customFilter ?? this.customFilter),
      customIntensity: clearCustomFilter
          ? null
          : (customIntensity ?? this.customIntensity),
    );
  }

  Map<String, dynamic> toJson() => {
    'scale': scale,
    'nx': nx,
    'ny': ny,
    if (customFilter != null) 'customFilter': customFilter!.name,
    if (customIntensity != null) 'customIntensity': customIntensity,
  };

  factory FourCutSlotEdit.fromJson(Map<String, dynamic> json) {
    final filterName = json['customFilter']?.toString();
    FourCutColorFilter? filter;
    if (filterName != null && filterName.isNotEmpty) {
      filter = FourCutColorFilter.values
          .where((e) => e.name == filterName)
          .firstOrNull;
    }
    return FourCutSlotEdit(
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      nx: (json['nx'] as num?)?.toDouble() ?? 0.0,
      ny: (json['ny'] as num?)?.toDouble() ?? 0.0,
      customFilter: filter,
      customIntensity: (json['customIntensity'] as num?)?.toDouble(),
    );
  }
}

/// 이미지 파일 경로별 원본 가로/세로 비율 공용 캐시 (구도 맞추기 ↔ 프레임 결과 100% 일치 보장)
final Map<String, double> _sharedNaturalRatioCache = {};

/// 컷 이미지 렌더링 헬퍼 (원본 비율 유지 + 구도 오프셋 + 줌 + 색감 필터 통합)
Widget buildTransformedCutImage({
  required File file,
  required FourCutSlotEdit edit,
  required FourCutColorFilter globalFilter,
  required double globalIntensity,
}) {
  return _TransformedCutImage(
    file: file,
    edit: edit,
    globalFilter: globalFilter,
    globalIntensity: globalIntensity,
  );
}

class _TransformedCutImage extends StatefulWidget {
  final File file;
  final FourCutSlotEdit edit;
  final FourCutColorFilter globalFilter;
  final double globalIntensity;

  const _TransformedCutImage({
    required this.file,
    required this.edit,
    required this.globalFilter,
    required this.globalIntensity,
  });

  @override
  State<_TransformedCutImage> createState() => _TransformedCutImageState();
}

class _TransformedCutImageState extends State<_TransformedCutImage> {
  double? _natRatio;

  @override
  void initState() {
    super.initState();
    _resolveRatio();
  }

  @override
  void didUpdateWidget(covariant _TransformedCutImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
      _resolveRatio();
    }
  }

  void _resolveRatio() {
    final key = widget.file.path;
    final cached = _sharedNaturalRatioCache[key];
    if (cached != null) {
      _natRatio = cached;
      return;
    }
    _natRatio = null;
    final stream = FileImage(widget.file).resolve(const ImageConfiguration());
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        final w = info.image.width.toDouble();
        final h = info.image.height.toDouble();
        stream.removeListener(listener);
        if (h > 0) {
          final r = w / h;
          _sharedNaturalRatioCache[key] = r;
          if (mounted) setState(() => _natRatio = r);
        }
      },
      onError: (_, _) => stream.removeListener(listener),
    );
    stream.addListener(listener);
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.edit;
    final activeFilter = edit.customFilter ?? widget.globalFilter;
    final activeIntensity = edit.customFilter != null
        ? (edit.customIntensity ?? 1.0)
        : widget.globalIntensity;
    final colorFilter = activeFilter.buildColorFilter(activeIntensity);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final slotRatio = h > 0 ? w / h : 1.0;
        final natRatio = _natRatio ?? _sharedNaturalRatioCache[widget.file.path] ?? slotRatio;

        double drawW = w;
        double drawH = h;
        if (natRatio > slotRatio) {
          drawH = h;
          drawW = h * natRatio;
        } else if (natRatio < slotRatio) {
          drawW = w;
          drawH = w / natRatio;
        }

        final maxTx = math.max(0.0, (drawW * edit.scale - w) * 0.5);
        final maxTy = math.max(0.0, (drawH * edit.scale - h) * 0.5);
        final tx = (edit.nx * w * 0.5).clamp(-maxTx, maxTx);
        final ty = (edit.ny * h * 0.5).clamp(-maxTy, maxTy);

        Widget img = Image.file(
          widget.file,
          fit: BoxFit.fill,
          width: drawW,
          height: drawH,
        );
        if (colorFilter != null) {
          img = ColorFiltered(colorFilter: colorFilter, child: img);
        }

        return ClipRect(
          child: OverflowBox(
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: Transform.translate(
              offset: Offset(tx, ty),
              child: Transform.scale(
                scale: edit.scale,
                child: img,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 전용 풀스크린 컷 구도 맞추기(크롭/줌/드래그) 화면
class FourCutCropPage extends StatefulWidget {
  final List<File?> photos;
  final List<FourCutSlotEdit> initialEdits;
  final int initialIndex;
  final int cutCount;
  final double Function(int index) aspectRatioResolver;
  final FourCutColorFilter globalFilter;
  final double globalIntensity;
  final Color accentColor;

  const FourCutCropPage({
    super.key,
    required this.photos,
    required this.initialEdits,
    required this.initialIndex,
    required this.cutCount,
    required this.aspectRatioResolver,
    required this.globalFilter,
    required this.globalIntensity,
    required this.accentColor,
  });

  @override
  State<FourCutCropPage> createState() => _FourCutCropPageState();
}

class _FourCutCropPageState extends State<FourCutCropPage> {
  late int _currentIdx;
  late List<FourCutSlotEdit> _drafts;
  final Map<String, double> _naturalRatios = {};

  double _startScale = 1.0;
  double _startNx = 0.0;
  double _startNy = 0.0;
  Offset _startFocal = Offset.zero;
  double _viewportW = 240.0;
  double _viewportH = 280.0;

  @override
  void initState() {
    super.initState();
    _currentIdx = widget.initialIndex.clamp(0, widget.cutCount - 1);
    _drafts = List<FourCutSlotEdit>.from(widget.initialEdits);
    _loadNaturalRatio(widget.photos[_currentIdx]);
  }

  void _loadNaturalRatio(File? file) {
    if (file == null) return;
    final key = file.path;
    if (_naturalRatios.containsKey(key)) return;
    final provider = FileImage(file);
    final stream = provider.resolve(const ImageConfiguration());
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        final w = info.image.width.toDouble();
        final h = info.image.height.toDouble();
        stream.removeListener(listener);
        if (h > 0 && mounted) {
          setState(() {
            _naturalRatios[key] = w / h;
          });
        }
      },
      onError: (_, _) {
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
  }

  FourCutSlotEdit get _curEdit => _drafts[_currentIdx];

  void _updateCurrent(FourCutSlotEdit next) {
    setState(() {
      _drafts[_currentIdx] = next;
    });
  }

  void _stepCut(int delta) {
    int next = (_currentIdx + delta + widget.cutCount) % widget.cutCount;
    for (int step = 0; step < widget.cutCount; step++) {
      final candidate =
          (_currentIdx + delta * (step + 1) + widget.cutCount * 2) %
          widget.cutCount;
      if (widget.photos[candidate] != null) {
        next = candidate;
        break;
      }
    }
    setState(() => _currentIdx = next);
    _loadNaturalRatio(widget.photos[next]);
  }

  void _resetCurrent() {
    _updateCurrent(
      _curEdit.copyWith(scale: 1.0, nx: 0.0, ny: 0.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final file = widget.photos[_currentIdx];
    final ratio = widget.aspectRatioResolver(_currentIdx);
    final activeFilter = _curEdit.customFilter ?? widget.globalFilter;
    final activeIntensity = _curEdit.customFilter != null
        ? (_curEdit.customIntensity ?? 1.0)
        : widget.globalIntensity;
    final colorFilter = activeFilter.buildColorFilter(activeIntensity);

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090D16),
        elevation: 0,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            '취소',
            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
          ),
        ),
        leadingWidth: 64,
        centerTitle: true,
        title: Text(
          '0${_currentIdx + 1}번 컷 구도 맞추기',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _resetCurrent,
            child: const Text(
              '초기화',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              '한 손가락 드래그 · 두 손가락 확대/축소',
              style: TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth - 48;
                  final maxH = constraints.maxHeight - 40;
                  double boxW = maxW;
                  double boxH = boxW / ratio;
                  if (boxH > maxH) {
                    boxH = maxH;
                    boxW = boxH * ratio;
                  }
                  _viewportW = math.max(120, boxW);
                  _viewportH = math.max(120, boxH);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: (details) {
                      _startScale = _curEdit.scale;
                      _startNx = _curEdit.nx;
                      _startNy = _curEdit.ny;
                      _startFocal = details.focalPoint;
                    },
                    onScaleUpdate: (details) {
                      final nextScale = (_startScale * details.scale).clamp(
                        1.0,
                        3.0,
                      );
                      final natRatio = file != null
                          ? (_naturalRatios[file.path] ?? ratio)
                          : ratio;
                      double drawW = _viewportW;
                      double drawH = _viewportH;
                      if (natRatio > ratio) {
                        drawH = _viewportH;
                        drawW = _viewportH * natRatio;
                      } else if (natRatio < ratio) {
                        drawW = _viewportW;
                        drawH = _viewportW / natRatio;
                      }
                      final maxNx = math.max(
                        0.0,
                        (drawW * nextScale - _viewportW) / _viewportW,
                      );
                      final maxNy = math.max(
                        0.0,
                        (drawH * nextScale - _viewportH) / _viewportH,
                      );
                      final delta = details.focalPoint - _startFocal;
                      final nextNx = (_startNx + delta.dx / (_viewportW * 0.5))
                          .clamp(-maxNx, maxNx);
                      final nextNy = (_startNy + delta.dy / (_viewportH * 0.5))
                          .clamp(-maxNy, maxNy);
                      _updateCurrent(
                        _curEdit.copyWith(
                          scale: nextScale,
                          nx: nextNx,
                          ny: nextNy,
                        ),
                      );
                    },
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (file != null)
                            SizedBox(
                              width: _viewportW,
                              height: _viewportH,
                              child: OverflowBox(
                                maxWidth: double.infinity,
                                maxHeight: double.infinity,
                                child: Transform.translate(
                                  offset: Offset(
                                    _curEdit.nx * _viewportW * 0.5,
                                    _curEdit.ny * _viewportH * 0.5,
                                  ),
                                  child: Transform.scale(
                                    scale: _curEdit.scale,
                                    child: Builder(
                                      builder: (_) {
                                        final natRatio =
                                            _naturalRatios[file.path] ?? ratio;
                                        double drawW = _viewportW;
                                        double drawH = _viewportH;
                                        if (natRatio > ratio) {
                                          // 가로가 더 긴 원본 사진 → 높이를 컷에 맞추고 좌우 원본 영역 노출
                                          drawH = _viewportH;
                                          drawW = _viewportH * natRatio;
                                        } else if (natRatio < ratio) {
                                          // 세로가 더 긴 원본 사진 → 가로를 컷에 맞추고 상하 원본 영역 노출
                                          drawW = _viewportW;
                                          drawH = _viewportW / natRatio;
                                        }
                                        Widget img = Image.file(
                                          file,
                                          fit: BoxFit.fill,
                                          width: drawW,
                                          height: drawH,
                                        );
                                        if (colorFilter != null) {
                                          img = ColorFiltered(
                                            colorFilter: colorFilter,
                                            child: img,
                                          );
                                        }
                                        return img;
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            const Text(
                              '사진이 없는 컷입니다',
                              style: TextStyle(color: Colors.white54),
                            ),
                          // 주변 어두운 마스크 + 밝은 크롭 박스
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _CropMaskOverlayPainter(
                                  holeSize: Size(_viewportW, _viewportH),
                                  cornerColor: widget.accentColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '확대 배율',
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          children: [
                            _zoomStepBtn(
                              Icons.remove,
                              () => _updateCurrent(
                                _curEdit.copyWith(
                                  scale: (_curEdit.scale - 0.15).clamp(1.0, 3.0),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                '${_curEdit.scale.toStringAsFixed(1)}×',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            _zoomStepBtn(
                              Icons.add,
                              () => _updateCurrent(
                                _curEdit.copyWith(
                                  scale: (_curEdit.scale + 0.15).clamp(1.0, 3.0),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => _stepCut(-1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('‹ 이전 컷'),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '0${_currentIdx + 1} / 0${widget.cutCount}',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => _stepCut(1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('다음 컷 ›'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, _drafts),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.accentColor,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            '완료',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _zoomStepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Icon(icon, size: 16, color: Colors.white),
      ),
    );
  }
}

class _CropMaskOverlayPainter extends CustomPainter {
  final Size holeSize;
  final Color cornerColor;

  const _CropMaskOverlayPainter({
    required this.holeSize,
    required this.cornerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final holeRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.5),
      width: holeSize.width,
      height: holeSize.height,
    );
    final holeRRect = RRect.fromRectAndRadius(
      holeRect,
      const Radius.circular(8),
    );

    final maskPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(holeRRect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      maskPath,
      Paint()..color = const Color(0xB8090D16),
    );

    // 외곽 흰색 실선
    canvas.drawRRect(
      holeRRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // 3×3 삼분할 가이드라인
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..strokeWidth = 0.9;
    for (int i = 1; i <= 2; i++) {
      final dx = holeRect.left + holeRect.width * (i / 3);
      final dy = holeRect.top + holeRect.height * (i / 3);
      canvas.drawLine(
        Offset(dx, holeRect.top),
        Offset(dx, holeRect.bottom),
        gridPaint,
      );
      canvas.drawLine(
        Offset(holeRect.left, dy),
        Offset(holeRect.right, dy),
        gridPaint,
      );
    }

    // 모서리 강조 브래킷
    final bracketPaint = Paint()
      ..color = cornerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    const len = 14.0;
    // TL
    canvas.drawPath(
      Path()
        ..moveTo(holeRect.left, holeRect.top + len)
        ..lineTo(holeRect.left, holeRect.top)
        ..lineTo(holeRect.left + len, holeRect.top),
      bracketPaint,
    );
    // TR
    canvas.drawPath(
      Path()
        ..moveTo(holeRect.right - len, holeRect.top)
        ..lineTo(holeRect.right, holeRect.top)
        ..lineTo(holeRect.right, holeRect.top + len),
      bracketPaint,
    );
    // BL
    canvas.drawPath(
      Path()
        ..moveTo(holeRect.left, holeRect.bottom - len)
        ..lineTo(holeRect.left, holeRect.bottom)
        ..lineTo(holeRect.left + len, holeRect.bottom),
      bracketPaint,
    );
    // BR
    canvas.drawPath(
      Path()
        ..moveTo(holeRect.right - len, holeRect.bottom)
        ..lineTo(holeRect.right, holeRect.bottom)
        ..lineTo(holeRect.right, holeRect.bottom - len),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CropMaskOverlayPainter oldDelegate) =>
      oldDelegate.holeSize != holeSize || oldDelegate.cornerColor != cornerColor;
}

/// OS/기기 편차 없는 벡터 장식 위젯 (리본, 체리, 크리스마스 트리, 네잎클로버)
enum FourCutVectorDecoType {
  ribbonBow,
  pearlDot,
  cherryPair,
  daisyFlower,
  christmasTree,
  hollyBerry,
  giftBox,
  fourLeafClover,
  sparkleStar,
}

class FourCutVectorDeco extends StatelessWidget {
  final FourCutVectorDecoType type;
  final double size;

  const FourCutVectorDeco({
    super.key,
    required this.type,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _VectorDecoPainter(type)),
    );
  }
}

class _VectorDecoPainter extends CustomPainter {
  final FourCutVectorDecoType type;
  const _VectorDecoPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    switch (type) {
      case FourCutVectorDecoType.ribbonBow:
        final fillL = Paint()..color = const Color(0xFFF472B6);
        final fillR = Paint()..color = const Color(0xFFF9A8D4);
        final stroke = Paint()
          ..color = const Color(0xFFBE185D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round;
        final leftWing = Path()
          ..moveTo(w * 0.5, h * 0.5)
          ..cubicTo(w * 0.25, h * 0.14, w * 0.05, h * 0.28, w * 0.14, h * 0.5)
          ..cubicTo(w * 0.05, h * 0.72, w * 0.25, h * 0.86, w * 0.5, h * 0.5)
          ..close();
        final rightWing = Path()
          ..moveTo(w * 0.5, h * 0.5)
          ..cubicTo(w * 0.75, h * 0.14, w * 0.95, h * 0.28, w * 0.86, h * 0.5)
          ..cubicTo(w * 0.95, h * 0.72, w * 0.75, h * 0.86, w * 0.5, h * 0.5)
          ..close();
        canvas.drawPath(leftWing, fillL);
        canvas.drawPath(leftWing, stroke);
        canvas.drawPath(rightWing, fillR);
        canvas.drawPath(rightWing, stroke);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          w * 0.12,
          Paint()..color = const Color(0xFFFFF1F5),
        );
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.12, stroke);
        break;
      case FourCutVectorDecoType.pearlDot:
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          w * 0.34,
          Paint()..color = const Color(0xFFFFF1F5),
        );
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          w * 0.34,
          Paint()
            ..color = const Color(0xFFF472B6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          Offset(w * 0.4, h * 0.4),
          w * 0.1,
          Paint()..color = Colors.white,
        );
        break;
      case FourCutVectorDecoType.cherryPair:
        final stem = Paint()
          ..color = const Color(0xFF15803D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        final stemPath = Path()
          ..moveTo(w * 0.52, h * 0.18)
          ..quadraticBezierTo(w * 0.36, h * 0.42, w * 0.30, h * 0.68)
          ..moveTo(w * 0.52, h * 0.18)
          ..quadraticBezierTo(w * 0.66, h * 0.42, w * 0.72, h * 0.64);
        canvas.drawPath(stemPath, stem);
        final cStroke = Paint()
          ..color = const Color(0xFF9F1239)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1;
        canvas.drawCircle(
          Offset(w * 0.30, h * 0.70),
          w * 0.20,
          Paint()..color = const Color(0xFFFB7185),
        );
        canvas.drawCircle(Offset(w * 0.30, h * 0.70), w * 0.20, cStroke);
        canvas.drawCircle(
          Offset(w * 0.70, h * 0.66),
          w * 0.20,
          Paint()..color = const Color(0xFFF43F5E),
        );
        canvas.drawCircle(Offset(w * 0.70, h * 0.66), w * 0.20, cStroke);
        break;
      case FourCutVectorDecoType.daisyFlower:
        final petal = Paint()..color = Colors.white;
        final pStroke = Paint()
          ..color = const Color(0xFFFDA4AF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;
        for (int i = 0; i < 5; i++) {
          final a = -math.pi / 2 + i * (2 * math.pi / 5);
          final cx = w * 0.5 + math.cos(a) * w * 0.24;
          final cy = h * 0.5 + math.sin(a) * h * 0.24;
          canvas.drawCircle(Offset(cx, cy), w * 0.16, petal);
          canvas.drawCircle(Offset(cx, cy), w * 0.16, pStroke);
        }
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          w * 0.14,
          Paint()..color = const Color(0xFFFBBF24),
        );
        break;
      case FourCutVectorDecoType.christmasTree:
        canvas.drawRect(
          Rect.fromLTWH(w * 0.42, h * 0.78, w * 0.16, h * 0.16),
          Paint()..color = const Color(0xFF92400E),
        );
        final topTier = Path()
          ..moveTo(w * 0.5, h * 0.16)
          ..lineTo(w * 0.8, h * 0.48)
          ..lineTo(w * 0.2, h * 0.48)
          ..close();
        final botTier = Path()
          ..moveTo(w * 0.5, h * 0.36)
          ..lineTo(w * 0.88, h * 0.78)
          ..lineTo(w * 0.12, h * 0.78)
          ..close();
        canvas.drawPath(botTier, Paint()..color = const Color(0xFF15803D));
        canvas.drawPath(topTier, Paint()..color = const Color(0xFF22C55E));
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.12),
          w * 0.09,
          Paint()..color = const Color(0xFFFDE047),
        );
        canvas.drawCircle(
          Offset(w * 0.42, h * 0.56),
          w * 0.06,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.drawCircle(
          Offset(w * 0.62, h * 0.66),
          w * 0.06,
          Paint()..color = const Color(0xFFFBBF24),
        );
        break;
      case FourCutVectorDecoType.hollyBerry:
        final leaf = Path()
          ..moveTo(w * 0.18, h * 0.72)
          ..quadraticBezierTo(w * 0.26, h * 0.24, w * 0.82, h * 0.28)
          ..quadraticBezierTo(w * 0.68, h * 0.74, w * 0.18, h * 0.72)
          ..close();
        canvas.drawPath(leaf, Paint()..color = const Color(0xFF22C55E));
        canvas.drawCircle(
          Offset(w * 0.46, h * 0.60),
          w * 0.10,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.drawCircle(
          Offset(w * 0.62, h * 0.48),
          w * 0.09,
          Paint()..color = const Color(0xFFDC2626),
        );
        break;
      case FourCutVectorDecoType.giftBox:
        final box = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.34, w * 0.64, h * 0.52),
          const Radius.circular(2.5),
        );
        canvas.drawRRect(box, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawRect(
          Rect.fromLTWH(w * 0.44, h * 0.34, w * 0.12, h * 0.52),
          Paint()..color = const Color(0xFFDC2626),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.18, h * 0.54, w * 0.64, h * 0.12),
          Paint()..color = const Color(0xFFDC2626),
        );
        break;
      case FourCutVectorDecoType.fourLeafClover:
        final leafPaint = Paint()..color = const Color(0xFF10B981);
        final leafStroke = Paint()
          ..color = const Color(0xFF047857)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        for (int i = 0; i < 4; i++) {
          final a = math.pi / 4 + i * (math.pi / 2);
          final cx = w * 0.5 + math.cos(a) * w * 0.18;
          final cy = h * 0.5 + math.sin(a) * h * 0.18;
          canvas.drawCircle(Offset(cx, cy), w * 0.18, leafPaint);
          canvas.drawCircle(Offset(cx, cy), w * 0.18, leafStroke);
        }
        break;
      case FourCutVectorDecoType.sparkleStar:
        final p = Path()
          ..moveTo(w * 0.5, h * 0.1)
          ..quadraticBezierTo(w * 0.52, h * 0.48, w * 0.9, h * 0.5)
          ..quadraticBezierTo(w * 0.52, h * 0.52, w * 0.5, h * 0.9)
          ..quadraticBezierTo(w * 0.48, h * 0.52, w * 0.1, h * 0.5)
          ..quadraticBezierTo(w * 0.48, h * 0.48, w * 0.5, h * 0.1)
          ..close();
        canvas.drawPath(p, Paint()..color = const Color(0xFFFDE047));
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _VectorDecoPainter oldDelegate) =>
      oldDelegate.type != type;
}
