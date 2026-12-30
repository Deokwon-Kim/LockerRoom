import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:lockerroom/data/mock_exam_badge_data.dart';
import 'package:lockerroom/page/feed/feed_upload_page.dart';
import 'package:lockerroom/provider/tab_provider.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:lockerroom/service/mock_exam_ranking_service.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

String _keepAllSheet(String text) {
  return text
      .split('\n')
      .map(
        (line) => line
            .split(' ')
            .map((word) => word.characters.join('\u2060'))
            .join(' '),
      )
      .join('\n');
}

String _gradeComment(String grade) {
  switch (grade) {
    case '1등급':
      return '찐팬 인증 완료! 2026시즌 기록부터 응원가까지\n완벽하게 기억하고 있어요.';
    case '2등급':
      return '대단해요! 직관력 만점의 진성 열혈팬이에요.';
    case '3등급':
      return '좋아요! 구장 갈 때마다 빛나는 응원단장 후보예요.';
    case '4등급':
      return '잘하고 있어요! 조금만 더 익히면 금방 1등급이에요.';
    default:
      return '귀여운 야린이 입문 중! 다음 직관 전에 한 번 더 도전해봐요.';
  }
}

String _formatTeamShort(String raw) {
  return raw
      .replaceAll(' ', '')
      .replaceAll(
        RegExp(r'(베어스|트윈스|라이온즈|타이거즈|이글스|자이언츠|랜더스|위즈|다이노스|히어로즈)$'),
        '',
      );
}

String _formatTeamDisplay(String raw) {
  final key = raw.replaceAll(' ', '');
  switch (key) {
    case '두산베어스':
      return '두산 베어스';
    case 'LG트윈스':
      return 'LG 트윈스';
    case '삼성라이온즈':
      return '삼성 라이온즈';
    case 'KIA타이거즈':
      return 'KIA 타이거즈';
    case '한화이글스':
      return '한화 이글스';
    case '롯데자이언츠':
      return '롯데 자이언츠';
    case 'SSG랜더스':
      return 'SSG 랜더스';
    case 'KT위즈':
      return 'KT 위즈';
    case 'NC다이노스':
      return 'NC 다이노스';
    case '키움히어로즈':
      return '키움 히어로즈';
    case '대한민국':
      return '대한민국 대표팀';
    default:
      return raw.isEmpty ? '구단' : raw;
  }
}

String _formatSheetDate(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$m.$d $hh:$mm';
}

Future<void> showMockExamShareSheet(
  BuildContext context, {
  required String teamName,
  required Color teamColor,
  required String nickname,
  required int score,
  required int correct,
  required int total,
  required String grade,
  required int elapsedMs,
  required DateTime submittedAt,
  bool isBest = false,
  int? rank,
  int? totalCount,
  int? topPercent,
  String? commentOverride,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _MockExamShareSheet(
      teamName: teamName,
      teamColor: teamColor,
      nickname: nickname,
      score: score,
      correct: correct,
      total: total,
      grade: grade,
      elapsedMs: elapsedMs,
      submittedAt: submittedAt,
      isBest: isBest,
      rank: rank,
      totalCount: totalCount,
      topPercent: topPercent,
      commentOverride: commentOverride,
    ),
  );
}

class _MockExamShareSheet extends StatefulWidget {
  final String teamName;
  final Color teamColor;
  final String nickname;
  final int score;
  final int correct;
  final int total;
  final String grade;
  final int elapsedMs;
  final DateTime submittedAt;
  final bool isBest;
  final int? rank;
  final int? totalCount;
  final int? topPercent;
  final String? commentOverride;

  const _MockExamShareSheet({
    required this.teamName,
    required this.teamColor,
    required this.nickname,
    required this.score,
    required this.correct,
    required this.total,
    required this.grade,
    required this.elapsedMs,
    required this.submittedAt,
    required this.isBest,
    this.rank,
    this.totalCount,
    this.topPercent,
    this.commentOverride,
  });

  @override
  State<_MockExamShareSheet> createState() => _MockExamShareSheetState();
}

class _MockExamShareSheetState extends State<_MockExamShareSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _isBusy = false;
  MockExamBadgeDef? _equippedBadge;

  @override
  void initState() {
    super.initState();
    _loadEquippedBadge();
  }

  Future<void> _loadEquippedBadge() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || uid.isEmpty) return;
      final state = await MockExamRankingService.fetchMyBadgeState(uid: uid);
      final id = state.equippedId;
      if (id == null || !mounted) return;
      final def = findMockExamBadge(id);
      if (def != null && mounted) {
        setState(() => _equippedBadge = def);
      }
    } catch (_) {}
  }

  String get _teamTitle => _formatTeamDisplay(widget.teamName);
  String get _teamShort => _formatTeamShort(widget.teamName);

  String get _rankBadgeText {
    if (widget.rank == null || widget.totalCount == null) return '-';
    if (widget.totalCount == 1) return '${widget.rank}위 · 수석';
    return '${widget.rank}위 · ${widget.topPercent ?? 100}%';
  }

  String get _shareText {
    final rankLine = widget.rank == null || widget.totalCount == null
        ? ''
        : widget.totalCount == 1
        ? ' · 우리 팀 ${widget.rank}위 (현재 수석!)'
        : ' · 우리 팀 ${widget.rank}위 (상위 ${widget.topPercent ?? 100}%)';
    return '📝 2026 ilu 구단 모의고사 · $_teamTitle 영역\n결과: ${widget.score}점 (${widget.correct}/${widget.total}) · ${widget.grade}$rankLine\n다들 우리 팀 영역 몇 등급 나오는지 도전해보세요!\n\n#구단모의고사 #$_teamShort';
  }

  Future<File?> _capturePng() async {
    try {
      for (int i = 0; i < 2; i++) {
        await WidgetsBinding.instance.endOfFrame;
        final boundary =
            _cardKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
        if (boundary == null) {
          await Future.delayed(const Duration(milliseconds: 60));
          continue;
        }
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null || byteData.lengthInBytes == 0) continue;
        final dir = await getTemporaryDirectory();
        final file = File(
          '${dir.path}/ilu_mock_report_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
        if (file.existsSync() && file.lengthSync() > 0) return file;
      }
      return null;
    } catch (e) {
      debugPrint('[MockExamShareSheet] 캡처 실패: $e');
      return null;
    }
  }

  Future<void> _shareToLounge() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final file = await _capturePng();
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (file == null) {
      LiquidGlassToast.show(
        context,
        '성적표 이미지를 준비하지 못했어요.',
        type: LiquidGlassToastType.warning,
      );
      return;
    }

    final uploadProvider = context.read<UploadProvider>();
    final tabProvider = context.read<TabProvider>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    FirebaseAnalytics.instance.logEvent(
      name: 'mock_exam_share',
      parameters: {
        'channel': 'lounge',
        'team': widget.teamName,
        'grade': widget.grade,
      },
    );
    DevAnalyticsService.instance.logUsage(
      category: 'mock_exam_share',
      key: 'lounge',
      label: '라운지 공유',
    );
    Navigator.of(context).pop(); // 바텀시트 닫기

    uploadProvider.setImages([file]);
    uploadProvider.setInitialCaption(_shareText);
    rootNav.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '피드_업로드'),
        builder: (_) => FeedUploadPage(
          onUploaded: () {
            tabProvider.setSelectedIndex(1, force: true);
            rootNav.popUntil((route) => route.isFirst);
          },
        ),
      ),
    );
  }

  Future<void> _shareExternal() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final file = await _capturePng();
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (file == null) {
      LiquidGlassToast.show(
        context,
        '성적표 이미지를 준비하지 못했어요.',
        type: LiquidGlassToastType.warning,
      );
      return;
    }

    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : const Rect.fromLTWH(0, 0, 100, 100);
    FirebaseAnalytics.instance.logEvent(
      name: 'mock_exam_share',
      parameters: {
        'channel': 'external',
        'team': widget.teamName,
        'grade': widget.grade,
      },
    );
    DevAnalyticsService.instance.logUsage(
      category: 'mock_exam_share',
      key: 'external',
      label: '이미지 저장/외부 공유',
    );
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      text: _shareText,
      sharePositionOrigin: origin,
    );
  }

  Future<void> _saveToGallery() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final file = await _capturePng();
    if (!mounted) return;

    if (file == null) {
      setState(() => _isBusy = false);
      LiquidGlassToast.show(
        context,
        '성적표 이미지를 준비하지 못했어요.',
        type: LiquidGlassToastType.warning,
      );
      return;
    }

    try {
      await Gal.putImage(file.path);
      if (!mounted) return;
      LiquidGlassToast.show(context, '앨범에 성적표를 저장했어요!');
    } catch (_) {
      if (!mounted) return;
      LiquidGlassToast.show(
        context,
        '앨범 저장 권한을 확인해주세요.',
        type: LiquidGlassToastType.warning,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const paper = Color(0xFFFCFCFA);
    const ink = Color(0xFF14161A);
    const sub = Color(0xFF474D59);
    const rule = Color(0xFF1E2229);
    const rose = Color(0xFFE11D48);
    const roseSoft = Color(0xFFFFF1F2);
    const gold = Color(0xFF9A6B13);
    const goldSoft = Color(0xFFFBF1D6);
    const goldBorder = Color(0xFFEDD69B);

    final comment = widget.commentOverride ?? _gradeComment(widget.grade);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '성적표 공유하기',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: sub),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // 캡처 대상 성적표 포토카드
                RepaintBoundary(
                  key: _cardKey,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: rule, width: 2),
                    ),
                    child: Stack(
                      children: [
                        if (widget.isBest)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: goldSoft,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: goldBorder),
                              ),
                              child: const Text(
                                'BEST',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: gold,
                                ),
                              ),
                            ),
                          ),
                        Column(
                          children: [
                            const Text.rich(
                              TextSpan(
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: sub,
                                ),
                                children: [
                                  TextSpan(text: '2026학년도 '),
                                  TextSpan(
                                    text: 'ilu',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  TextSpan(text: ' 야구능력시험'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              '모의고사 성적통지표',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: widget.teamColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$_teamTitle 영역',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: widget.teamColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_equippedBadge != null) ...[
                                  Image.asset(
                                    _equippedBadge!.assetPath,
                                    width: 18,
                                    height: 18,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  '수험생: ${widget.nickname} · ${_formatSheetDate(widget.submittedAt)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: sub,
                                  ),
                                ),
                              ],
                            ),
                            if (_equippedBadge != null) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: goldSoft,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: goldBorder),
                                ),
                                child: Text(
                                  _equippedBadge!.buildTitle(_teamShort),
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: gold,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Transform.rotate(
                              angle: -0.12,
                              child: Container(
                                width: 92,
                                height: 92,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: roseSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: rose, width: 3),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      widget.grade,
                                      style: const TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.6,
                                        color: rose,
                                      ),
                                    ),
                                    const Text(
                                      '채점 완료',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: rose,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${widget.score}점',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.6,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4F6FA),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _MiniStat(
                                      k: '맞힌 문항',
                                      v: '${widget.correct} / ${widget.total}',
                                      color: ink,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 24,
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                  Expanded(
                                    child: _MiniStat(
                                      k: widget.rank != null ? '영역 석차' : '등급',
                                      v: widget.rank != null
                                          ? _rankBadgeText
                                          : widget.grade,
                                      color: rose,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 24,
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                  Expanded(
                                    child: _MiniStat(
                                      k: '풀이 시간',
                                      v: MockExamRankingService.formatElapsed(
                                        widget.elapsedMs,
                                      ),
                                      color: ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _keepAllSheet(comment),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.48,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(height: 1, color: const Color(0xFFCBD5E1)),
                            const SizedBox(height: 8),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'ilu',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    color: ink,
                                  ),
                                ),
                                Text(
                                  '야구 덕질 앱 ilu에서 내 등급 확인하기',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isBusy ? null : _shareToLounge,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.teamColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: _isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                              children: [
                                TextSpan(
                                  text: 'ilu',
                                  style: TextStyle(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                TextSpan(text: ' 라운지에 공유하기'),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _shareExternal,
                        icon: const Icon(Icons.share_rounded, size: 16),
                        label: const Text(
                          '외부 SNS 공유',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ink,
                          backgroundColor: const Color(0xFFF8FAFC),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _saveToGallery,
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text(
                          '앨범에 저장',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ink,
                          backgroundColor: const Color(0xFFF8FAFC),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String k;
  final String v;
  final Color color;

  const _MiniStat({required this.k, required this.v, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          k,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF474D59),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          v,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}
