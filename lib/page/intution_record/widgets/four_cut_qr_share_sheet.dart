import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';

/// 이닝필름 네컷 공유용 QR 바텀시트
/// - Firebase Storage (`four_cut_shares/{shareId}.png`) 업로드
/// - Firestore (`four_cut_shares/{shareId}`) 7일 만료 메타 기록
/// - `https://ilu-playground.web.app/film/?id={shareId}` QR 생성 (`qr` 패키지 로컬 렌더링)
/// - 친구는 앱 설치 없이 기본 카메라로 스캔 → 웹에서 즉시 이미지 저장
class FourCutQrShareSheet extends StatefulWidget {
  final Uint8List imageBytes;
  final String? cachedShareId;
  final String? teamName;
  final ValueChanged<String>? onShareCreated;

  const FourCutQrShareSheet({
    super.key,
    required this.imageBytes,
    this.cachedShareId,
    this.teamName,
    this.onShareCreated,
  });

  static Future<void> show(
    BuildContext context, {
    required Uint8List imageBytes,
    String? cachedShareId,
    String? teamName,
    ValueChanged<String>? onShareCreated,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FourCutQrShareSheet(
        imageBytes: imageBytes,
        cachedShareId: cachedShareId,
        teamName: teamName,
        onShareCreated: onShareCreated,
      ),
    );
  }

  static Future<void> showFromFile(
    BuildContext context, {
    required File file,
    String? cachedShareId,
    String? teamName,
    ValueChanged<String>? onShareCreated,
  }) async {
    final bytes = await file.readAsBytes();
    if (!context.mounted) return;
    await show(
      context,
      imageBytes: bytes,
      cachedShareId: cachedShareId,
      teamName: teamName,
      onShareCreated: onShareCreated,
    );
  }

  @override
  State<FourCutQrShareSheet> createState() => _FourCutQrShareSheetState();
}

class _FourCutQrShareSheetState extends State<FourCutQrShareSheet> {
  static const Color _navy = Color(0xFF0D1526);
  static const Color _muted = Color(0xFF64748B);
  static const Color _line = Color(0xFFE2E8F0);
  static const String _baseUrl = 'https://ilu-playground.web.app/film/';

  final GlobalKey _qrCaptureKey = GlobalKey();
  bool _loading = true;
  String? _error;
  String? _shareId;
  DateTime? _expiresAt;

  String get _shareUrl => '$_baseUrl?id=$_shareId';

  @override
  void initState() {
    super.initState();
    _prepareShare();
  }

  String _generateShareId() {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random.secure();
    return List.generate(16, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<void> _prepareShare() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    if (widget.cachedShareId != null && widget.cachedShareId!.isNotEmpty) {
      setState(() {
        _shareId = widget.cachedShareId;
        _expiresAt = DateTime.now().add(const Duration(days: 7));
        _loading = false;
      });
      return;
    }

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw StateError('로그인 후 QR 공유를 이용할 수 있어요.');
      }

      final id = _generateShareId();
      final ref = FirebaseStorage.instance.ref('four_cut_shares/$id.png');
      await ref.putData(
        widget.imageBytes,
        SettableMetadata(contentType: 'image/png'),
      );
      final imageUrl = await ref.getDownloadURL();
      final now = DateTime.now();
      final expires = now.add(const Duration(days: 7));

      await FirebaseFirestore.instance
          .collection('four_cut_shares')
          .doc(id)
          .set({
            'imageUrl': imageUrl,
            'ownerUid': uid,
            'teamName': widget.teamName ?? '',
            'createdAt': Timestamp.fromDate(now),
            'expiresAt': Timestamp.fromDate(expires),
          });

      widget.onShareCreated?.call(id);
      if (!mounted) return;
      setState(() {
        _shareId = id;
        _expiresAt = expires;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'QR 생성에 실패했어요.\n네트워크 상태를 확인하고 다시 시도해 주세요.';
        _loading = false;
      });
    }
  }

  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}.$m.$day';
  }

  Future<void> _copyLink() async {
    if (_shareId == null) return;
    await Clipboard.setData(ClipboardData(text: _shareUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('공유 링크를 복사했어요'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveQrImage() async {
    try {
      final boundary =
          _qrCaptureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      await Gal.putImageBytes(byteData.buffer.asUint8List());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR 이미지를 앨범에 저장했어요'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR 저장에 실패했어요'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _shareLink() async {
    if (_shareId == null) return;
    await Share.share(
      '친구가 ilu inning film 네컷을 공유했어요!\n앱 없이 아래 링크에서 바로 저장할 수 있어요.\n$_shareUrl',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, bottom + 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'ilu',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: _muted,
                ),
              ),
              Text(
                '  inning film',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.1,
                  color: _muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'QR로 네컷 공유하기',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: _navy,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '친구가 기본 카메라로 스캔하면 앱 없이 바로 저장돼요',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _muted,
            ),
          ),
          const SizedBox(height: 18),

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  CircularProgressIndicator(color: _navy, strokeWidth: 2.5),
                  SizedBox(height: 14),
                  Text(
                    '공유용 QR 코드를 만들고 있어요',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _prepareShare,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('다시 시도'),
                  ),
                ],
              ),
            )
          else ...[
            RepaintBoundary(
              key: _qrCaptureKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFC),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _line, width: 1.5),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _navy, width: 1.5),
                      ),
                      child: SizedBox(
                        width: 176,
                        height: 176,
                        child: CustomPaint(
                          painter: _QrPainter(data: _shareUrl, color: _navy),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        _expiresAt != null
                            ? '7일 후 자동 만료 · ${_formatDate(_expiresAt!)}까지'
                            : '7일 후 자동 만료',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: _navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _copyLink,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _navy,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '링크 복사',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saveQrImage,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _navy,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'QR 저장',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _shareLink,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '링크 공유하기',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final String data;
  final Color color;

  _QrPainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);
    final count = qrImage.moduleCount;
    final moduleSize = size.width / count;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (qrImage.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(
              col * moduleSize,
              row * moduleSize,
              moduleSize + 0.35,
              moduleSize + 0.35,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.color != color;
}
