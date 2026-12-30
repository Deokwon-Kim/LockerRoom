import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

/// 라운지 피드·상세 페이지 공통 본문 렌더러 (실시간 A/B 투표 포함).
///
/// 일반 텍스트는 그대로 출력하고,
/// `📊 오늘의 투표 (...)` 또는 `📊 투표` 블록이 포함된 게시글은
/// 클릭·실시간 집계가 가능한 ILU 미니 투표 카드로 렌더링합니다.
class IluSharedPollText extends StatefulWidget {
  final String rawText;
  final String? postId;
  final TextStyle? textStyle;
  final List<String> stripHashtags;

  const IluSharedPollText({
    super.key,
    required this.rawText,
    this.postId,
    this.textStyle,
    this.stripHashtags = const [],
  });

  @override
  State<IluSharedPollText> createState() => _IluSharedPollTextState();
}

class _IluSharedPollTextState extends State<IluSharedPollText> {
  bool _submitting = false;

  Future<void> _castVote(String postId, int choice) async {
    if (_submitting) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      LiquidGlassToast.show(
        context,
        '로그인 후 투표할 수 있어요.',
        type: LiquidGlassToastType.warning,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final ref = FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('poll_votes')
          .doc('summary');

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data() ?? <String, dynamic>{};
        final votersRaw = data['voters'];
        final voters = votersRaw is Map
            ? Map<String, dynamic>.from(votersRaw)
            : <String, dynamic>{};
        final prevChoice = (voters[uid] as num?)?.toInt();
        if (prevChoice == choice) return;

        var countA = (data['countA'] as num?)?.toInt() ?? 0;
        var countB = (data['countB'] as num?)?.toInt() ?? 0;

        if (prevChoice == 0) {
          countA = (countA - 1).clamp(0, 999999);
        } else if (prevChoice == 1) {
          countB = (countB - 1).clamp(0, 999999);
        }

        if (choice == 0) {
          countA += 1;
        } else {
          countB += 1;
        }

        voters[uid] = choice;
        tx.set(ref, {
          'countA': countA,
          'countB': countB,
          'voters': voters,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (_) {
      if (mounted) {
        LiquidGlassToast.show(context, '투표를 반영하지 못했어요.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _stripTrailingDuplicateHashtags(
    String text,
    List<String> hashtags,
  ) {
    if (hashtags.isEmpty || text.trim().isEmpty) return text;
    final tagSet = hashtags
        .map((t) => t.trim().replaceFirst(RegExp(r'^#+'), '').toLowerCase())
        .where((t) => t.isNotEmpty)
        .toSet();
    if (tagSet.isEmpty) return text;

    final lines = text.split('\n');
    while (lines.isNotEmpty) {
      final last = lines.last.trim();
      if (last.isEmpty) {
        lines.removeLast();
        continue;
      }
      final tokens = last.split(RegExp(r'\s+'));
      final isOnlyDuplicateHashtags = tokens.every((tok) {
        if (!tok.startsWith('#') || tok.length < 2) return false;
        final normalized = tok.replaceFirst(RegExp(r'^#+'), '').toLowerCase();
        return tagSet.contains(normalized);
      });
      if (isOnlyDuplicateHashtags) {
        lines.removeLast();
      } else {
        break;
      }
    }
    return lines.join('\n').trimRight();
  }

  @override
  Widget build(BuildContext context) {
    final rawText = _stripTrailingDuplicateHashtags(
      widget.rawText,
      widget.stripHashtags,
    );
    final defaultStyle =
        widget.textStyle ??
        TextStyle(fontSize: 14, height: 1.48, color: context.textPrimary);

    final dailyIdx = rawText.indexOf('📊 오늘의 투표 (');
    final customIdx = rawText.indexOf('📊 투표\n');
    final markerIdx = dailyIdx != -1 ? dailyIdx : customIdx;

    if (markerIdx == -1) {
      return rawText.isEmpty
          ? const SizedBox.shrink()
          : Text(rawText, style: defaultStyle);
    }

    final isDaily = dailyIdx != -1;
    final caption = rawText.substring(0, markerIdx).trim();
    final pollBlock = rawText.substring(markerIdx).trim();
    final lines = pollBlock.split('\n').map((e) => e.trim()).toList();
    if (lines.length < 3) {
      return Text(rawText, style: defaultStyle);
    }

    String fallbackBadge = isDaily ? 'DAILY VOTE' : 'LOUNGE VOTE';
    if (isDaily) {
      final totalMatch = RegExp(r'\((\d+명 참여)\)').firstMatch(lines[0]);
      final totalText = totalMatch?.group(1) ?? '';
      if (totalText.isNotEmpty) {
        fallbackBadge = 'DAILY VOTE · $totalText';
      }
    }

    final question = lines[1].replaceAll(RegExp(r'^"|"$'), '');
    final optLine = lines[2];

    String optA = '';
    String optB = '';
    int initialPctA = 0;
    int initialPctB = 0;
    bool hasInitialPct = false;

    final pctMatch = RegExp(
      r'^A\.\s*(.+?)\s*\((\d+)%\)\s*/\s*B\.\s*(.+?)\s*\((\d+)%\)$',
    ).firstMatch(optLine);
    if (pctMatch != null) {
      optA = pctMatch.group(1) ?? '';
      initialPctA = int.tryParse(pctMatch.group(2) ?? '') ?? 0;
      optB = pctMatch.group(3) ?? '';
      initialPctB = int.tryParse(pctMatch.group(4) ?? '') ?? 0;
      hasInitialPct = true;
    } else {
      final simpleMatch = RegExp(
        r'^A\.\s*(.+?)\s*/\s*B\.\s*(.+?)$',
      ).firstMatch(optLine);
      if (simpleMatch == null) {
        return Text(rawText, style: defaultStyle);
      }
      optA = simpleMatch.group(1) ?? '';
      optB = simpleMatch.group(2) ?? '';
    }

    final myPickLine = lines.length >= 4 && lines[3].startsWith('내 선택:')
        ? lines[3]
        : '';

    final postId = widget.postId;
    if (postId == null || postId.isEmpty) {
      return _buildCard(
        context,
        caption: caption,
        defaultStyle: defaultStyle,
        headerBadge: fallbackBadge,
        question: question,
        optA: optA,
        optB: optB,
        pctA: initialPctA,
        pctB: initialPctB,
        showBars: hasInitialPct,
        myChoice: null,
        myPickLine: myPickLine,
        onVote: null,
      );
    }

    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final summaryStream = FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .collection('poll_votes')
        .doc('summary')
        .snapshots();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: summaryStream,
      builder: (context, snap) {
        final data = snap.data?.data();
        final liveA = (data?['countA'] as num?)?.toInt() ?? 0;
        final liveB = (data?['countB'] as num?)?.toInt() ?? 0;
        final liveTotal = liveA + liveB;
        final votersRaw = data?['voters'];
        final int? myChoice = (votersRaw is Map && currentUid.isNotEmpty)
            ? (votersRaw[currentUid] as num?)?.toInt()
            : null;

        final useLive = liveTotal > 0;
        final pctA = useLive
            ? ((liveA / liveTotal) * 100).round()
            : initialPctA;
        final pctB = useLive ? 100 - pctA : initialPctB;
        final badge = useLive
            ? '${isDaily ? "DAILY VOTE" : "LOUNGE VOTE"} · $liveTotal명 참여'
            : (isDaily ? fallbackBadge : 'LOUNGE VOTE · 눌러서 투표');

        return _buildCard(
          context,
          caption: caption,
          defaultStyle: defaultStyle,
          headerBadge: badge,
          question: question,
          optA: optA,
          optB: optB,
          pctA: pctA,
          pctB: pctB,
          showBars: useLive || hasInitialPct,
          myChoice: myChoice,
          myPickLine: myChoice != null
              ? '내 선택: ${myChoice == 0 ? "A. $optA" : "B. $optB"}'
              : myPickLine,
          onVote: (idx) => _castVote(postId, idx),
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required String caption,
    required TextStyle defaultStyle,
    required String headerBadge,
    required String question,
    required String optA,
    required String optB,
    required int pctA,
    required int pctB,
    required bool showBars,
    required int? myChoice,
    required String myPickLine,
    required ValueChanged<int>? onVote,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF252E42) : const Color(0xFFF4F6FA);
    final cardBorder = isDark
        ? const Color(0xFF2A3347)
        : const Color(0xFFE5E9F2);
    final colorA = isDark ? const Color(0xFF93C5FD) : const Color(0xFF131230);
    final colorB = isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);
    final optBg = isDark ? const Color(0xFF1B2232) : Colors.white;

    Widget buildOptionRow(int idx, String label, int pct, Color fillColor) {
      final selected = myChoice == idx;
      return GestureDetector(
        onTap: onVote == null ? null : () => onVote(idx),
        behavior: HitTestBehavior.opaque,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: optBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? fillColor : cardBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Stack(
              children: [
                if (showBars)
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (pct / 100).clamp(0.0, 1.0),
                      child: Container(
                        color: fillColor.withValues(
                          alpha: isDark ? 0.22 : 0.10,
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        showBars ? '$pct%' : '선택',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: showBars
                              ? (selected ? fillColor : context.textSecondary)
                              : context.textMuted,
                        ),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (caption.isNotEmpty) ...[
          Text(caption, style: defaultStyle),
          const SizedBox(height: 10),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                headerBadge,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                question,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 11),
              buildOptionRow(0, 'A. $optA', pctA, colorA),
              const SizedBox(height: 8),
              buildOptionRow(1, 'B. $optB', pctB, colorB),
              if (myPickLine.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(
                  myPickLine,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
