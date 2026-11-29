import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:provider/provider.dart';

/// 티켓북 전용 실물 티켓 전체 촬영/선택 뷰
class TicketBookCameraPage extends StatefulWidget {
  const TicketBookCameraPage({super.key});

  @override
  State<TicketBookCameraPage> createState() => _TicketBookCameraPageState();
}

class _TicketBookCameraPageState extends State<TicketBookCameraPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TicketScanProvider>().initCamera();
      }
    });
  }

  void _returnCapturedResult(TicketScanProvider scanProvider) {
    if (!mounted) return;
    final game = scanProvider.selectedMatchedGame;
    final dateObj = scanProvider.selectedDate ?? DateTime.now();
    final formattedDate = DateFormat('yyyy.MM.dd').format(dateObj);
    final scannedSeat = scanProvider.seatController.text.trim().isNotEmpty
        ? scanProvider.seatController.text.trim()
        : (scanProvider.parsedResult?.seatType?.trim() ?? '');

    Navigator.pop(context, <String, dynamic>{
      'imageFile': scanProvider.scannedImageFile,
      'date': formattedDate,
      'stadium': game?.stadium ?? '',
      'homeTeam': game?.homeTeam ?? '',
      'awayTeam': game?.awayTeam ?? '',
      'seat': scannedSeat,
      'gameId': game?.gameId,
    });
  }

  Future<void> _pickGalleryAndReturn(TicketScanProvider scanProvider) async {
    final success = await scanProvider.pickGalleryAndScan();
    if (!mounted || !success) return;
    _returnCapturedResult(scanProvider);
  }

  @override
  Widget build(BuildContext context) {
    final scanProvider = context.watch<TicketScanProvider>();
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;

    if (!scanProvider.isCameraInitialized ||
        scanProvider.cameraController == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (scanProvider.errorMessage != null) ...[
                  const Icon(
                    Icons.error_outline,
                    color: Colors.amber,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    scanProvider.errorMessage!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: teamColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text(
                      '갤러리에서 실물 티켓 선택',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: scanProvider.isProcessing
                        ? null
                        : () => _pickGalleryAndReturn(scanProvider),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () =>
                        context.read<TicketScanProvider>().initCamera(),
                    child: const Text(
                      '카메라 다시 시도',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ] else ...[
                  CircularProgressIndicator(color: teamColor),
                  const SizedBox(height: 16),
                  const Text(
                    '실물 티켓 카메라를 준비하고 있습니다...',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(child: CameraPreview(scanProvider.cameraController!)),

          // 실물 티켓 전체 크기 세로형 가이드 오버레이
          CustomPaint(
            painter: _FullTicketGuidePainter(
              guideColor: Colors.white,
              overlayColor: Colors.black.withValues(alpha: 0.58),
              strokeWidth: 3.5,
              cornerRadius: 16.0,
              cornerLength: 34.0,
            ),
          ),

          // 상단 헤더
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      '실물 티켓 촬영',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => scanProvider.toggleFlash(),
                      icon: Icon(
                        scanProvider.isFlashOn
                            ? Icons.flash_on
                            : Icons.flash_off,
                        color: scanProvider.isFlashOn
                            ? Colors.amber
                            : Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 가이드 상단 안내 문구
          Positioned(
            top: MediaQuery.sizeOf(context).height * 0.115,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '실물 티켓 전체가 가이드 안에 들어오게 맞춰주세요',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // 하단 셔터 및 갤러리 버튼
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24, left: 32, right: 32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    GestureDetector(
                      onTap: scanProvider.isProcessing
                          ? null
                          : () async {
                              final success = await scanProvider
                                  .takePictureAndScan();
                              if (!mounted || !success) return;
                              _returnCapturedResult(scanProvider);
                            },
                      child: Container(
                        width: 76,
                        height: 76,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: scanProvider.isProcessing
                          ? null
                          : () => _pickGalleryAndReturn(scanProvider),
                      icon: const Icon(
                        Icons.photo_library_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (scanProvider.isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.7),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: teamColor),
                    const SizedBox(height: 20),
                    Text(
                      scanProvider.statusMessage.isNotEmpty
                          ? scanProvider.statusMessage
                          : '실물 티켓 정보를 읽고 있습니다...',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FullTicketGuidePainter extends CustomPainter {
  final Color guideColor;
  final Color overlayColor;
  final double strokeWidth;
  final double cornerRadius;
  final double cornerLength;

  const _FullTicketGuidePainter({
    required this.guideColor,
    required this.overlayColor,
    required this.strokeWidth,
    required this.cornerRadius,
    required this.cornerLength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final boxWidth = size.width * 0.72;
    final boxHeight = math.min(size.height * 0.62, boxWidth * 1.95);
    final left = (size.width - boxWidth) / 2;
    final top = (size.height - boxHeight) * 0.48;
    final rect = Rect.fromLTWH(left, top, boxWidth, boxHeight);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(cornerRadius));

    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final cutoutPath = Path()..addRRect(rrect);
    final overlayPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      cutoutPath,
    );
    canvas.drawPath(overlayPath, Paint()..color = overlayColor);

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = guideColor.withValues(alpha: 0.35)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );

    final cornerPaint = Paint()
      ..color = guideColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(left, top + cornerLength)
      ..lineTo(left, top + cornerRadius)
      ..arcToPoint(
        Offset(left + cornerRadius, top),
        radius: Radius.circular(cornerRadius),
      )
      ..lineTo(left + cornerLength, top)
      ..moveTo(left + boxWidth - cornerLength, top)
      ..lineTo(left + boxWidth - cornerRadius, top)
      ..arcToPoint(
        Offset(left + boxWidth, top + cornerRadius),
        radius: Radius.circular(cornerRadius),
      )
      ..lineTo(left + boxWidth, top + cornerLength)
      ..moveTo(left + boxWidth, top + boxHeight - cornerLength)
      ..lineTo(left + boxWidth, top + boxHeight - cornerRadius)
      ..arcToPoint(
        Offset(left + boxWidth - cornerRadius, top + boxHeight),
        radius: Radius.circular(cornerRadius),
      )
      ..lineTo(left + boxWidth - cornerLength, top + boxHeight)
      ..moveTo(left + cornerLength, top + boxHeight)
      ..lineTo(left + cornerRadius, top + boxHeight)
      ..arcToPoint(
        Offset(left, top + boxHeight - cornerRadius),
        radius: Radius.circular(cornerRadius),
      )
      ..lineTo(left, top + boxHeight - cornerLength);

    canvas.drawPath(path, cornerPaint);
  }

  @override
  bool shouldRepaint(covariant _FullTicketGuidePainter oldDelegate) {
    return oldDelegate.guideColor != guideColor ||
        oldDelegate.overlayColor != overlayColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
