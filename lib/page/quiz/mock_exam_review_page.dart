import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/data/team_mock_exam_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// 실제 시험 응시 화면(2열 2×2 수능 시험지)과 1:1 동일한 레이아웃으로
/// 빨간 볼펜 채점 결과(정답 ○ 동그라미 / 오답 / 빗금)와 해설을 보여주는 전용 뷰.
/// - 그라데이션·파스텔톤 없이 솔리드 컬러(#FFFFFF / #14161A / #1E2229 / #C81E1E)로 마감.
class MockExamReviewPage extends StatefulWidget {
  final String teamTitle;
  final Color teamColor;
  final List<QuizQuestionModel> questions;
  final Map<int, int> picks;
  final String? gradeLabel;
  final int? rawScore;
  final int? maxRawScore;
  final String finishLabel;
  final VoidCallback? onGoToReport;

  const MockExamReviewPage({
    super.key,
    required this.teamTitle,
    required this.teamColor,
    required this.questions,
    required this.picks,
    this.gradeLabel,
    this.rawScore,
    this.maxRawScore,
    this.finishLabel = '성적표 보기 →',
    this.onGoToReport,
  });

  @override
  State<MockExamReviewPage> createState() => _MockExamReviewPageState();
}

class _MockExamReviewPageState extends State<MockExamReviewPage> {
  static const Color _inkColor = Color(0xFF14161A);
  static const Color _inkSub = Color(0xFF4B5563);
  static const Color _ruleColor = Color(0xFF1E2229);
  static const Color _dividerColor = Color(0xFF9CA3AF);
  static const Color _redPen = Color(0xFFC81E1E);

  static const List<String> _circledDigits = ['①', '②', '③', '④', '⑤'];

  int _currentPage = 0;
  bool _showExplanation = true;
  bool _isSharing = false;
  final Map<int, GlobalKey> _pageShareKeys = {};

  GlobalKey _shareKeyForPage(int page) =>
      _pageShareKeys.putIfAbsent(page, () => GlobalKey());

  int get _pageCount => (widget.questions.length / 4).ceil().clamp(1, 99);

  Future<void> _shareCurrentSheet(int displayRaw, int displayMax) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _shareKeyForPage(_currentPage).currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final dir = await getTemporaryDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/ilu_exam_review_p${_currentPage + 1}_$ts.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      final gradeText = widget.gradeLabel != null ? ' ${widget.gradeLabel}' : '';
      final box = context.findRenderObject() as RenderBox?;
      final origin = (box != null && box.hasSize && !box.size.isEmpty)
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 1, 1);
      await Share.shareXFiles(
        [XFile(file.path)],
        text:
            '2026시즌 ilu 야구 모의고사 · ${widget.teamTitle}\n'
            '$displayRaw/$displayMax점$gradeText 채점 시험지 (${_currentPage + 1}/$_pageCount쪽)\n'
            '야구팬들의 놀이터, ilu',
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('채점 시험지 공유에 실패했어요: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _goToPage(int page) {
    final target = page.clamp(0, _pageCount - 1);
    if (target == _currentPage) return;
    setState(() => _currentPage = target);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.questions.length;
    int correctCount = 0;
    int computedRaw = 0;
    int computedMax = 0;
    for (var i = 0; i < total; i++) {
      final q = widget.questions[i];
      final pts = mockExamQuestionPoints(q);
      computedMax += pts;
      if (widget.picks[i] == q.correctIndex) {
        correctCount++;
        computedRaw += pts;
      }
    }
    final wrongCount = total - correctCount;
    final displayRaw = widget.rawScore ?? computedRaw;
    final displayMax = widget.maxRawScore ?? computedMax;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
      backgroundColor: paperColor,
      body: SafeArea(
        child: Column(
          children: [
            // 1. 실제 시험지 상단 헤더와 1:1 동일
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
              decoration: const BoxDecoration(
                color: paperColor,
                border: Border(bottom: BorderSide(color: _ruleColor, width: 2)),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            size: 26,
                            color: _inkColor,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          const Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                height: 1.1,
                                color: _inkSub,
                              ),
                              children: [
                                TextSpan(text: '2026시즌 '),
                                TextSpan(
                                  text: 'ilu',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                TextSpan(text: ' 야구 모의고사'),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.teamTitle} 영역',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              height: 1.15,
                              color: _inkColor,
                            ),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: _isSharing
                                  ? null
                                  : () => _shareCurrentSheet(
                                      displayRaw,
                                      displayMax,
                                    ),
                              tooltip: '채점 시험지 공유',
                              icon: Icon(
                                _isSharing
                                    ? Icons.hourglass_top_rounded
                                    : Icons.ios_share_rounded,
                                size: 20,
                                color: _inkColor,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_currentPage + 1}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: _inkColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.teamColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '채점 결과 · $displayRaw/$displayMax점 · O $correctCount · X $wrongCount',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(
                          () => _showExplanation = !_showExplanation,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _showExplanation ? _inkColor : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _inkColor, width: 1.1),
                          ),
                          child: Text(
                            _showExplanation ? '해설 ON' : '해설 OFF',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _showExplanation
                                  ? Colors.white
                                  : _inkColor,
                            ),
                          ),
                        ),
                      ),
                      if (widget.onGoToReport != null)
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onGoToReport!();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _redPen,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '성적표 →',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // 2. 실제 시험지와 동일한 2열(좌 2문항 · 우 2문항) 채점 본문 (좌우 스와이프 페이지 전환 지원)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: (details) {
                  final v = details.primaryVelocity ?? 0;
                  if (v < -260) {
                    _goToPage(_currentPage + 1);
                  } else if (v > 260) {
                    _goToPage(_currentPage - 1);
                  }
                },
                child: Container(
                  color: paperColor,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: SingleChildScrollView(
                    key: ValueKey<int>(_currentPage),
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
                    child: RepaintBoundary(
                      key: _shareKeyForPage(_currentPage),
                      child: Container(
                        color: paperColor,
                        padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 캡처 이미지 상단 헤더
                            Container(
                              padding: const EdgeInsets.only(bottom: 8),
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: _ruleColor,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text.rich(
                                        TextSpan(
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: _inkSub,
                                          ),
                                          children: [
                                            TextSpan(text: '2026시즌 '),
                                            TextSpan(
                                              text: 'ilu',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                            TextSpan(text: ' 야구 모의고사 · 채점 시험지'),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        '${widget.teamTitle} (${_currentPage + 1}/$_pageCount쪽)',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: _inkColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_currentPage == 0)
                                    Transform.rotate(
                                      angle: -0.05,
                                      child: Text.rich(
                                        TextSpan(
                                          children: [
                                            if (widget.gradeLabel != null)
                                              TextSpan(
                                                text: '${widget.gradeLabel}  ',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w900,
                                                  color: _redPen,
                                                ),
                                              ),
                                            TextSpan(
                                              text: '$displayRaw',
                                              style: const TextStyle(
                                                fontSize: 32,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: -1.2,
                                                height: 1.0,
                                                color: _redPen,
                                              ),
                                            ),
                                            TextSpan(
                                              text: ' / $displayMax점',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: _redPen,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    Text(
                                      '$displayRaw / $displayMax점',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: _redPen,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            _buildTwoColumnSheet(_currentPage),
                            const SizedBox(height: 12),
                            // 캡처 이미지 하단 워터마크
                            Container(
                              padding: const EdgeInsets.only(top: 6),
                              decoration: const BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: _dividerColor,
                                    width: 0.8,
                                  ),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '야구팬들의 놀이터',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: _inkSub,
                                    ),
                                  ),
                                  Text(
                                    'ilu',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      color: Color(0xFF131230),
                                    ),
                                  ),
                                ],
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
            ),

            // 3. 실제 시험지와 동일한 하단 OMR 답안지 + 이전/다음 쪽 이동 바
            Container(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: _ruleColor, width: 2)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1..19 번호 스트립 (정답=검은 테두리/흰 배경, 오답=빨간 솔리드)
                  Row(
                    children: List.generate(total, (i) {
                      final ok =
                          widget.picks[i] == widget.questions[i].correctIndex;
                      final inCurrentPage = (i ~/ 4) == _currentPage;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => _goToPage(i ~/ 4),
                          child: Container(
                            height: 20,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ok ? Colors.white : _redPen,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: inCurrentPage
                                    ? _inkColor
                                    : (ok ? const Color(0xFFCBD5E1) : _redPen),
                                width: inCurrentPage ? 1.8 : 1.0,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              alignment: Alignment.center,
                              children: [
                                if (ok)
                                  Center(
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _redPen,
                                          width: 1.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                Center(
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 8.2,
                                      fontWeight: FontWeight.w900,
                                      color: ok ? _inkColor : Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      if (_currentPage > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _goToPage(_currentPage - 1),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _inkColor,
                              side: const BorderSide(color: _ruleColor),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              '← 이전 쪽',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        flex: _currentPage > 0 ? 2 : 1,
                        child: ElevatedButton(
                          onPressed: _currentPage < _pageCount - 1
                              ? () => _goToPage(_currentPage + 1)
                              : () {
                                  Navigator.of(context).pop();
                                  widget.onGoToReport?.call();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.teamColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            _currentPage < _pageCount - 1
                                ? '다음 쪽 (${_currentPage + 2}/$_pageCount) →'
                                : widget.finishLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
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
      ),
      ),
    );
  }

  /// 실제 시험지와 똑같은 2열(좌 2문항 · 중앙 실선 · 우 2문항) 레이아웃
  Widget _buildTwoColumnSheet(int pageIndex) {
    final start = pageIndex * 4;
    final indices = <int>[];
    for (var k = 0; k < 4; k++) {
      final idx = start + k;
      if (idx < widget.questions.length) indices.add(idx);
    }

    final left = indices.take(2).toList();
    final right = indices.skip(2).take(2).toList();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 좌측 열
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < left.length; j++) ...[
                    _buildQuestionCell(left[j]),
                    if (j < left.length - 1) const SizedBox(height: 28),
                  ],
                ],
              ),
            ),
          ),

          // 중앙 세로 실선 (실제 수능 시험지와 동일)
          Container(width: 1, color: _dividerColor),

          // 우측 열
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < right.length; j++) ...[
                    _buildQuestionCell(right[j]),
                    if (j < right.length - 1) const SizedBox(height: 28),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCell(int qIdx) {
    final q = widget.questions[qIdx];
    final picked = widget.picks[qIdx];
    final isCorrect = picked == q.correctIndex;
    final pts = mockExamQuestionPoints(q);
    final isSong = q.audioPath != null && q.audioPath!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isSong)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: _inkColor,
                borderRadius: BorderRadius.circular(3),
              ),
              child: const Text(
                '🎧 응원가',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        // 문제 번호 위 빨간 ○ / / 채점 마크 + 문항 텍스트
        Stack(
          clipBehavior: Clip.none,
          children: [
            // 빨간 손그림 동그라미(정답) / 빗금(오답)을 문제 번호 위에 겹침
            Positioned(
              left: -8,
              top: -8,
              width: 36,
              height: 34,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _RedPenMarkPainter(
                    isCorrect: isCorrect,
                    strokeWidth: isCorrect ? 2.5 : 2.9,
                  ),
                ),
              ),
            ),
            Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.42,
                  letterSpacing: -0.25,
                  color: _inkColor,
                ),
                children: [
                  TextSpan(
                    text: '${qIdx + 1}. ',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  TextSpan(text: q.question),
                  TextSpan(
                    text: ' [$pts점]',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _inkSub,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // 보기 ① ② ③ ④ (실제 시험지 스타일 + 채점 표시)
        ...List.generate(q.options.length, (optIdx) {
          final isPicked = picked == optIdx;
          final isAnswer = q.correctIndex == optIdx;
          final pickedOk = isCorrect && isPicked;
          final pickedWrong = !isCorrect && isPicked;
          final showRedAnswer = !isCorrect && isAnswer;
          final digit = optIdx < _circledDigits.length
              ? _circledDigits[optIdx]
              : '${optIdx + 1}.';

          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: showRedAnswer
                ? const EdgeInsets.only(bottom: 2)
                : EdgeInsets.zero,
            decoration: showRedAnswer
                ? const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: _redPen, width: 1.5),
                    ),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$digit ',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.32,
                    fontWeight: (pickedOk || showRedAnswer)
                        ? FontWeight.w900
                        : FontWeight.w600,
                    color: showRedAnswer
                        ? _redPen
                        : pickedWrong
                        ? const Color(0xFF94A3B8)
                        : _inkColor,
                  ),
                ),
                Expanded(
                  child: Text(
                    q.options[optIdx],
                    style: TextStyle(
                      fontSize: 12.2,
                      height: 1.36,
                      fontWeight: (pickedOk || showRedAnswer)
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: showRedAnswer
                          ? _redPen
                          : pickedWrong
                          ? const Color(0xFF94A3B8)
                          : _inkColor,
                      decoration: pickedWrong
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
                if (pickedOk)
                  const Padding(
                    padding: EdgeInsets.only(left: 3, top: 2),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 13,
                      color: _inkColor,
                    ),
                  )
                else if (showRedAnswer)
                  const Padding(
                    padding: EdgeInsets.only(left: 3, top: 1),
                    child: Text(
                      '정답',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: _redPen,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),

        // 미응답 표기
        if (picked == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              '※ 미응답',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: _redPen,
              ),
            ),
          ),

        // 해설 / 오답 노트 (컴팩트 인라인 메모)
        if (_showExplanation && q.explanation.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            decoration: BoxDecoration(
              color: paperColor,
              border: Border(
                left: BorderSide(
                  color: isCorrect ? _inkColor : _redPen,
                  width: 2.5,
                ),
              ),
            ),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 10.2,
                  height: 1.4,
                  color: Color(0xFF334155),
                ),
                children: [
                  TextSpan(
                    text: isCorrect ? '해설 ' : '오답 ',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: isCorrect ? _inkColor : _redPen,
                    ),
                  ),
                  TextSpan(text: q.explanation),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 손으로 빨간 볼펜 채점한 느낌의 ○(정답) / /(오답) 마크 페인터
class _RedPenMarkPainter extends CustomPainter {
  final bool isCorrect;
  final double strokeWidth;

  const _RedPenMarkPainter({required this.isCorrect, this.strokeWidth = 2.8});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC81E1E)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth;

    if (isCorrect) {
      final path = Path()
        ..moveTo(size.width * 0.52, size.height * 0.14)
        ..cubicTo(
          size.width * 0.78,
          size.height * 0.12,
          size.width * 0.90,
          size.height * 0.34,
          size.width * 0.86,
          size.height * 0.54,
        )
        ..cubicTo(
          size.width * 0.82,
          size.height * 0.78,
          size.width * 0.62,
          size.height * 0.89,
          size.width * 0.42,
          size.height * 0.85,
        )
        ..cubicTo(
          size.width * 0.18,
          size.height * 0.81,
          size.width * 0.10,
          size.height * 0.60,
          size.width * 0.14,
          size.height * 0.40,
        )
        ..cubicTo(
          size.width * 0.18,
          size.height * 0.20,
          size.width * 0.34,
          size.height * 0.13,
          size.width * 0.56,
          size.height * 0.16,
        );
      canvas.drawPath(path, paint);
    } else {
      canvas.drawLine(
        Offset(size.width * 0.80, size.height * 0.10),
        Offset(size.width * 0.18, size.height * 0.90),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RedPenMarkPainter oldDelegate) =>
      oldDelegate.isCorrect != isCorrect ||
      oldDelegate.strokeWidth != strokeWidth;
}
