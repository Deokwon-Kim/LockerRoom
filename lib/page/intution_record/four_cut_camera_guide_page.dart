import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:path_provider/path_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

/// 야구네컷 프레임 비율 맞춤 가이드 카메라 페이지
class FourCutCameraGuidePage extends StatefulWidget {
  final FourCutLayout layout;
  final List<File?> initialPhotos;
  final int initialIndex;
  final Color accentColor;

  const FourCutCameraGuidePage({
    super.key,
    required this.layout,
    required this.initialPhotos,
    this.initialIndex = 0,
    required this.accentColor,
  });

  @override
  State<FourCutCameraGuidePage> createState() => _FourCutCameraGuidePageState();
}

class _FourCutCameraGuidePageState extends State<FourCutCameraGuidePage>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  bool _initializing = true;
  String? _errorMessage;

  late List<File?> _photos;
  late int _activeIdx;
  int _cameraIndex = 0;
  FlashMode _flashMode = FlashMode.off;

  bool _showGrid = false;
  bool _showSilhouette = true;
  bool _autoSequence = false;
  bool _capturing = false;
  bool _isApplyingToFrame = false;
  int? _countdown;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _photos = List<File?>.generate(
      widget.layout.cutCount,
      (i) => i < widget.initialPhotos.length ? widget.initialPhotos[i] : null,
    );
    _activeIdx = widget.initialIndex.clamp(0, widget.layout.cutCount - 1);
    _initCameras();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      ctrl.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _startCamera(_cameraIndex);
    }
  }

  Future<void> _initCameras() async {
    setState(() {
      _initializing = true;
      _errorMessage = null;
    });
    try {
      final list = await availableCameras();
      if (!mounted) return;
      if (list.isEmpty) {
        setState(() {
          _initializing = false;
          _errorMessage = '사용 가능한 카메라를 찾을 수 없어요.';
        });
        return;
      }
      _cameras = list;
      final frontIdx = list.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _cameraIndex = frontIdx != -1 ? frontIdx : 0;
      await _startCamera(_cameraIndex);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _errorMessage = e.code.toLowerCase().contains('access')
            ? '카메라 권한이 필요합니다.\n기기 설정에서 카메라 권한을 허용해 주세요.'
            : '카메라를 시작하지 못했습니다. (${e.description ?? e.code})';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _errorMessage = '카메라를 불러오지 못했습니다.';
      });
    }
  }

  Future<void> _startCamera(int index) async {
    if (_cameras.isEmpty) return;
    final prev = _controller;
    _controller = null;
    await prev?.dispose();

    final desc = _cameras[index];
    final ctrl = CameraController(
      desc,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await ctrl.initialize();
      if (desc.lensDirection == CameraLensDirection.back) {
        await ctrl.setFlashMode(_flashMode);
      }
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _initializing = false;
        _errorMessage = null;
      });
    } on CameraException catch (e) {
      await ctrl.dispose();
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _errorMessage = e.code.toLowerCase().contains('access')
            ? '카메라 권한이 필요합니다.\n기기 설정에서 카메라 권한을 허용해 주세요.'
            : '카메라 초기화 실패: ${e.description ?? e.code}';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _capturing || _countdown != null) return;
    setState(() {
      _initializing = true;
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    });
    await _startCamera(_cameraIndex);
  }

  Future<void> _toggleFlash() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (_cameras[_cameraIndex].lensDirection == CameraLensDirection.front) {
      return;
    }
    final next = switch (_flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.torch,
      _ => FlashMode.off,
    };
    try {
      await ctrl.setFlashMode(next);
      if (mounted) setState(() => _flashMode = next);
    } catch (_) {}
  }

  double _targetAspectRatio(int idx) {
    switch (widget.layout) {
      case FourCutLayout.strip1x3:
      case FourCutLayout.strip:
      case FourCutLayout.landscape2x2:
        return 4 / 3;
      case FourCutLayout.grid:
      case FourCutLayout.gridStaggered:
      case FourCutLayout.grid2x3:
        return 3 / 4;
      case FourCutLayout.landscape1plus3:
        return idx == 0 ? 3 / 4 : 4 / 3;
    }
  }

  String _ratioLabel(int idx) {
    switch (widget.layout) {
      case FourCutLayout.strip1x3:
        return '4 : 3 와이드 컷';
      case FourCutLayout.strip:
        return '4 : 3 네컷';
      case FourCutLayout.grid:
        return '3 : 4 세로 인물 컷';
      case FourCutLayout.gridStaggered:
        return '3 : 4 스태거드 컷';
      case FourCutLayout.grid2x3:
        return '3 : 4 세로 앨범 컷';
      case FourCutLayout.landscape2x2:
        return '4 : 3 가로 단체 컷';
      case FourCutLayout.landscape1plus3:
        return idx == 0 ? '1번 메인 · 3 : 4 세로' : '${idx + 1}번 서브 · 4 : 3 가로';
    }
  }

  void _onShutterTap() {
    if (_capturing || _countdown != null) return;
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.mediumImpact();
    if (_autoSequence) {
      _runCountdownAndShoot(autoContinue: true);
    } else {
      _captureCurrentSlot();
    }
  }

  void _runCountdownAndShoot({required bool autoContinue}) {
    _countdownTimer?.cancel();
    setState(() => _countdown = 3);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = (_countdown ?? 1) - 1;
      if (next > 0) {
        setState(() => _countdown = next);
      } else {
        timer.cancel();
        setState(() => _countdown = null);
        final ok = await _captureCurrentSlot();
        if (!mounted || !ok || !autoContinue) return;
        final nextEmpty = _findNextEmptyAfter(_activeIdx);
        if (nextEmpty != null) {
          setState(() => _activeIdx = nextEmpty);
          await Future.delayed(const Duration(milliseconds: 350));
          if (mounted) _runCountdownAndShoot(autoContinue: true);
        }
      }
    });
  }

  int? _findNextEmptyAfter(int current) {
    for (int i = current + 1; i < _photos.length; i++) {
      if (_photos[i] == null) return i;
    }
    return null;
  }

  Future<bool> _captureCurrentSlot() async {
    final ctrl = _controller;
    if (ctrl == null ||
        !ctrl.value.isInitialized ||
        _capturing ||
        _isApplyingToFrame) {
      return false;
    }
    final wasIncompleteBefore = _photos.any((f) => f == null);
    setState(() => _capturing = true);
    try {
      final raw = await ctrl.takePicture();
      final isFront =
          _cameras.isNotEmpty &&
          _cameras[_cameraIndex].lensDirection == CameraLensDirection.front;
      final cropped = await _cropToGuideAspect(
        raw.path,
        _targetAspectRatio(_activeIdx),
        mirrorHorizontal: isFront,
      );
      if (!mounted) return false;
      final updatedPhotos = List<File?>.from(_photos);
      updatedPhotos[_activeIdx] = cropped;
      final allFilledNow = updatedPhotos.every((f) => f != null);
      final shouldAutoApply = wasIncompleteBefore && allFilledNow;

      setState(() {
        _photos[_activeIdx] = cropped;
        if (shouldAutoApply) {
          _isApplyingToFrame = true;
        } else if (!_autoSequence) {
          final nextEmpty = _findNextEmptyAfter(_activeIdx);
          if (nextEmpty != null) {
            _activeIdx = nextEmpty;
          } else if (_activeIdx < _photos.length - 1) {
            _activeIdx++;
          }
        }
      });

      if (shouldAutoApply) {
        await Future.delayed(const Duration(milliseconds: 650));
        if (mounted) {
          Navigator.pop(context, _photos);
        }
      }
      return true;
    } catch (e) {
      if (mounted) {
        LiquidGlassToast.show(context, '촬영에 실패했습니다: $e');
      }
      return false;
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<File> _cropToGuideAspect(
    String sourcePath,
    double targetAspect, {
    bool mirrorHorizontal = false,
  }) async {
    final bytes = await File(sourcePath).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final srcW = src.width.toDouble();
    final srcH = src.height.toDouble();
    final srcAspect = srcW / srcH;

    double cropW = srcW;
    double cropH = srcH;
    double cropX = 0;
    double cropY = 0;

    if (srcAspect > targetAspect) {
      cropW = srcH * targetAspect;
      cropX = (srcW - cropW) / 2;
    } else if (srcAspect < targetAspect) {
      cropH = srcW / targetAspect;
      cropY = (srcH - cropH) / 2;
    }

    const maxEdge = 1600.0;
    double outW = cropW;
    double outH = cropH;
    if (outW > maxEdge || outH > maxEdge) {
      final scale = maxEdge / (outW > outH ? outW : outH);
      outW *= scale;
      outH *= scale;
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (mirrorHorizontal) {
      canvas.translate(outW, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawImageRect(
      src,
      Rect.fromLTWH(cropX, cropY, cropW, cropH),
      Rect.fromLTWH(0, 0, outW, outH),
      Paint()..filterQuality = FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final outImg = await picture.toImage(outW.round(), outH.round());
    final pngBytes = await outImg.toByteData(format: ui.ImageByteFormat.png);
    src.dispose();
    outImg.dispose();

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/fourcut_${DateTime.now().millisecondsSinceEpoch}_$_activeIdx.png',
    );
    await file.writeAsBytes(pngBytes!.buffer.asUint8List());
    return file;
  }

  @override
  Widget build(BuildContext context) {
    final filledCount = _photos.where((f) => f != null).length;
    final targetAspect = _targetAspectRatio(_activeIdx);
    final isBackCamera =
        _cameras.isNotEmpty &&
        _cameras[_cameraIndex].lensDirection == CameraLensDirection.back;

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
            // 상단 바
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _circleIconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.pop(context, _photos),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: widget.accentColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '${_activeIdx + 1} / ${widget.layout.cutCount}컷 촬영 중',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isBackCamera) ...[
                        _circleIconButton(
                          icon: switch (_flashMode) {
                            FlashMode.auto => Icons.flash_auto_rounded,
                            FlashMode.torch => Icons.flash_on_rounded,
                            _ => Icons.flash_off_rounded,
                          },
                          onTap: _toggleFlash,
                        ),
                        const SizedBox(width: 6),
                      ],
                      _circleIconButton(
                        icon: Icons.grid_on_rounded,
                        active: _showGrid,
                        onTap: () => setState(() => _showGrid = !_showGrid),
                      ),
                      const SizedBox(width: 6),
                      _circleIconButton(
                        icon: Icons.person_outline_rounded,
                        active: _showSilhouette,
                        onTap: () =>
                            setState(() => _showSilhouette = !_showSilhouette),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 뷰파인더 + 비율 가이드라인 오버레이 + 미니 HUD
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth - 40;
                  final maxH = constraints.maxHeight - 48;
                  double boxW = maxW;
                  double boxH = boxW / targetAspect;
                  if (boxH > maxH) {
                    boxH = maxH;
                    boxW = boxH * targetAspect;
                  }
                  final guideRect = Rect.fromCenter(
                    center: Offset(
                      constraints.maxWidth / 2,
                      constraints.maxHeight / 2,
                    ),
                    width: boxW,
                    height: boxH,
                  );

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildCameraSurface(),
                      // 바깥 어두운 마스크 + 가이드 테두리
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _GuideMaskPainter(
                            guideRect: guideRect,
                            accentColor: widget.accentColor,
                            showGrid: _showGrid,
                          ),
                        ),
                      ),
                      // 상반신 실루엣 가이드
                      if (_showSilhouette)
                        Positioned.fromRect(
                          rect: guideRect,
                          child: IgnorePointer(
                            child: Center(
                              child: Opacity(
                                opacity: 0.34,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: 96,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(48),
                                        ),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      // 비율 라벨
                      Positioned(
                        left: 0,
                        right: 0,
                        top: guideRect.bottom - 28,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF090D16)
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              _ratioLabel(_activeIdx),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 우측 상단 미니 프레임 HUD
                      Positioned(
                        top: 10,
                        right: 12,
                        child: _buildMiniFrameHud(),
                      ),
                      // 카운트다운 오버레이
                      if (_countdown != null)
                        Container(
                          color: Colors.black.withValues(alpha: 0.3),
                          alignment: Alignment.center,
                          child: Text(
                            '$_countdown',
                            style: const TextStyle(
                              fontSize: 76,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),

            // 하단 컨트롤
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              color: const Color(0xFF090D16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _modeChip(
                        label: '1컷씩 촬영',
                        active: !_autoSequence,
                        onTap: () {
                          _countdownTimer?.cancel();
                          setState(() {
                            _autoSequence = false;
                            _countdown = null;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      _modeChip(
                        label: '3초 연속 촬영',
                        active: _autoSequence,
                        onTap: () => setState(() => _autoSequence = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: _switchCamera,
                        child: SizedBox(
                          width: 66,
                          child: Column(
                            children: [
                              _circleIconButton(
                                icon: Icons.cameraswitch_rounded,
                                onTap: _switchCamera,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isBackCamera ? '후면 직관' : '전면 셀피',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _onShutterTap,
                        child: Container(
                          width: 70,
                          height: 70,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _capturing
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 66,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, _photos),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.accentColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            filledCount > 0 ? '완료($filledCount)' : '완료',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
            if (_isApplyingToFrame)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.72),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111827),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: widget.accentColor,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '${_photos.length}컷 촬영 완료!',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '네컷 프레임에 자동으로 반영 중이에요...',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white70,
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
  }

  Widget _buildCameraSurface() {
    if (_initializing) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    if (_errorMessage != null ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_rounded,
                color: Colors.white54,
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? '카메라를 준비하는 중입니다.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: _initCameras,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                child: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      );
    }
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller!.value.previewSize?.height ?? 720,
          height: _controller!.value.previewSize?.width ?? 1280,
          child: CameraPreview(_controller!),
        ),
      ),
    );
  }

  Widget _buildMiniFrameHud() {
    final isSingleCol =
        widget.layout == FourCutLayout.strip1x3 ||
        widget.layout == FourCutLayout.strip;

    Widget slotCell(int idx, {double h = 22}) {
      final file = _photos[idx];
      final active = idx == _activeIdx;
      return GestureDetector(
        onTap: () {
          if (_countdown != null) return;
          setState(() => _activeIdx = idx);
        },
        child: Container(
          height: h,
          decoration: BoxDecoration(
            color: active
                ? widget.accentColor.withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: active
                  ? widget.accentColor
                  : file != null
                  ? Colors.white
                  : Colors.white24,
              width: active ? 1.6 : 0.8,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: file != null
              ? Image.file(file, fit: BoxFit.cover)
              : Center(
                  child: Text(
                    '${idx + 1}',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      color: active ? Colors.white : Colors.white70,
                    ),
                  ),
                ),
        ),
      );
    }

    Widget grid;
    if (isSingleCol) {
      grid = Column(
        children: [
          for (int i = 0; i < widget.layout.cutCount; i++) ...[
            if (i > 0) const SizedBox(height: 3),
            SizedBox(width: 44, child: slotCell(i, h: 15)),
          ],
        ],
      );
    } else if (widget.layout == FourCutLayout.landscape1plus3) {
      grid = SizedBox(
        width: 56,
        child: Row(
          children: [
            Expanded(child: slotCell(0, h: 47)),
            const SizedBox(width: 3),
            Expanded(
              child: Column(
                children: [
                  slotCell(1, h: 14),
                  const SizedBox(height: 2.5),
                  slotCell(2, h: 14),
                  const SizedBox(height: 2.5),
                  slotCell(3, h: 14),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      final rows = (widget.layout.cutCount / 2).ceil();
      grid = SizedBox(
        width: 54,
        child: Column(
          children: [
            for (int r = 0; r < rows; r++) ...[
              if (r > 0) const SizedBox(height: 3),
              Row(
                children: [
                  Expanded(child: slotCell(r * 2, h: 21)),
                  const SizedBox(width: 3),
                  Expanded(child: slotCell(r * 2 + 1, h: 21)),
                ],
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Column(
        children: [
          Text(
            widget.layout.label,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFFCBD5E1),
            ),
          ),
          const SizedBox(height: 5),
          grid,
        ],
      ),
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: active
              ? widget.accentColor.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.14),
          shape: BoxShape.circle,
          border: Border.all(
            color: active
                ? widget.accentColor
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Icon(icon, size: 17, color: Colors.white),
      ),
    );
  }

  Widget _modeChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? widget.accentColor.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? widget.accentColor
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}

class _GuideMaskPainter extends CustomPainter {
  final Rect guideRect;
  final Color accentColor;
  final bool showGrid;

  const _GuideMaskPainter({
    required this.guideRect,
    required this.accentColor,
    required this.showGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(guideRect, const Radius.circular(10)));
    final mask = Path.combine(PathOperation.difference, full, hole);

    canvas.drawPath(
      mask,
      Paint()..color = const Color(0xFF090D16).withValues(alpha: 0.68),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(guideRect, const Radius.circular(10)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    if (showGrid) {
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = 0.9;
      for (int i = 1; i <= 2; i++) {
        final dx = guideRect.left + guideRect.width * (i / 3);
        canvas.drawLine(
          Offset(dx, guideRect.top),
          Offset(dx, guideRect.bottom),
          gridPaint,
        );
        final dy = guideRect.top + guideRect.height * (i / 3);
        canvas.drawLine(
          Offset(guideRect.left, dy),
          Offset(guideRect.right, dy),
          gridPaint,
        );
      }
    }

    // 4개 모서리 코너 브라켓
    const cLen = 16.0;
    final cornerPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final l = guideRect.left;
    final r = guideRect.right;
    final t = guideRect.top;
    final b = guideRect.bottom;

    canvas.drawLine(Offset(l, t + cLen), Offset(l, t), cornerPaint);
    canvas.drawLine(Offset(l, t), Offset(l + cLen, t), cornerPaint);
    canvas.drawLine(Offset(r - cLen, t), Offset(r, t), cornerPaint);
    canvas.drawLine(Offset(r, t), Offset(r, t + cLen), cornerPaint);
    canvas.drawLine(Offset(l, b - cLen), Offset(l, b), cornerPaint);
    canvas.drawLine(Offset(l, b), Offset(l + cLen, b), cornerPaint);
    canvas.drawLine(Offset(r - cLen, b), Offset(r, b), cornerPaint);
    canvas.drawLine(Offset(r, b), Offset(r, b - cLen), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant _GuideMaskPainter oldDelegate) =>
      oldDelegate.guideRect != guideRect ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.showGrid != showGrid;
}
