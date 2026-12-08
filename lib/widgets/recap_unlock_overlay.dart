import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/utils/intuition_recap_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecapTriggerPayload {
  final String kicker;
  final String emoji;
  final String title;
  final String description;
  final int totalGames;
  final int visitedStadiumCount;
  final int totalDistanceKm;

  const RecapTriggerPayload({
    required this.kicker,
    required this.emoji,
    required this.title,
    required this.description,
    required this.totalGames,
    required this.visitedStadiumCount,
    required this.totalDistanceKm,
  });
}

/// 직관 리캡 해금·마일스톤·신규 구장·연말 결산 트리거 판별 및 풀스크린 오버레이
class RecapUnlockOverlay extends StatelessWidget {
  final RecapTriggerPayload payload;
  final Color teamColor;
  final VoidCallback onViewRecap;
  final VoidCallback onDismiss;

  const RecapUnlockOverlay({
    super.key,
    required this.payload,
    required this.teamColor,
    required this.onViewRecap,
    required this.onDismiss,
  });

  static const int minGamesToUnlock = 3;

  static Future<RecapTriggerPayload?> checkPendingTrigger({
    required List<Map<String, dynamic>> records,
    required int? selectedYear,
    required int visitedStadiumCount,
  }) async {
    if (records.length < minGamesToUnlock) return null;

    final prefs = await SharedPreferences.getInstance();
    final yearKey = selectedYear?.toString() ?? 'all';
    final recapData = IntuitionRecapData.fromRecords(records);
    final totalGames = recapData.totalGames;
    if (totalGames < minGamesToUnlock) return null;

    final currentStadiums = records
        .map((r) => (r['stadium'] ?? '').toString().trim())
        .where((s) => s.isNotEmpty)
        .toSet();

    // 1. 최초 해금 (3경기 달성)
    final unlockKey = 'recap_trigger_unlock_$yearKey';
    final seenStadiumsKey = 'recap_seen_stadiums_$yearKey';
    final prevStadiums = prefs.getStringList(seenStadiumsKey)?.toSet() ?? {};

    if (!(prefs.getBool(unlockKey) ?? false)) {
      await prefs.setBool(unlockKey, true);
      if (currentStadiums.isNotEmpty) {
        await prefs.setStringList(seenStadiumsKey, currentStadiums.toList());
      }
      return RecapTriggerPayload(
        kicker: 'RECAP UNLOCKED',
        emoji: '🗺️',
        title: '첫 KBO 직관 리캡이 완성됐어요!',
        description:
            '$totalGames경기를 기록해 나만의 발자취 지도가 열렸습니다.\n지금까지 달린 거리와 직관 추억을 확인해 보세요!',
        totalGames: totalGames,
        visitedStadiumCount: visitedStadiumCount,
        totalDistanceKm: recapData.totalDistanceKm,
      );
    }

    // 2. 연말 시즌 결산 (11월~12월)
    final now = DateTime.now();
    final isYearEndWindow =
        (now.month == 11 || now.month == 12) &&
        (selectedYear == null || selectedYear == now.year);
    final yearEndKey = 'recap_trigger_yearend_${selectedYear ?? now.year}';
    if (isYearEndWindow && !(prefs.getBool(yearEndKey) ?? false)) {
      await prefs.setBool(yearEndKey, true);
      return RecapTriggerPayload(
        kicker: 'SEASON FINALE',
        emoji: '❄️',
        title: '${selectedYear ?? now.year} 시즌 직관 총결산이 도착했어요!',
        description:
            '올 시즌 야구장을 누빈 발자취를\n한 편의 리캡 영상과 이미지로 간직해 보세요.',
        totalGames: totalGames,
        visitedStadiumCount: visitedStadiumCount,
        totalDistanceKm: recapData.totalDistanceKm,
      );
    }

    // 3. 마일스톤 돌파 (10, 20, 30, 40, 50경기)
    const milestones = [50, 40, 30, 20, 10];
    for (final m in milestones) {
      if (totalGames >= m) {
        final mKey = 'recap_trigger_milestone_${yearKey}_$m';
        if (!(prefs.getBool(mKey) ?? false)) {
          await prefs.setBool(mKey, true);
          return RecapTriggerPayload(
            kicker: '$m GAMES MILESTONE',
            emoji: '🔥',
            title: '벌써 $m번째 직관 달성!',
            description:
                '더 길어진 KBO 발자취와 직관 사진 타임라인이\n리캡에 새롭게 업데이트되었습니다.',
            totalGames: totalGames,
            visitedStadiumCount: visitedStadiumCount,
            totalDistanceKm: recapData.totalDistanceKm,
          );
        }
        break;
      }
    }

    // 4. 새 구장 첫 정복
    if (prevStadiums.isNotEmpty) {
      final newlyVisited = currentStadiums.difference(prevStadiums);
      if (newlyVisited.isNotEmpty) {
        final firstNew = newlyVisited.first;
        await prefs.setStringList(
          seenStadiumsKey,
          {...prevStadiums, ...currentStadiums}.toList(),
        );
        return RecapTriggerPayload(
          kicker: 'NEW STADIUM',
          emoji: '🏟️',
          title: '$firstNew 첫 도장 쾅!',
          description:
              '새로운 구장을 방문해 KBO 발자취 지도에\n새로운 이동 경로가 이어졌습니다!',
          totalGames: totalGames,
          visitedStadiumCount: visitedStadiumCount,
          totalDistanceKm: recapData.totalDistanceKm,
        );
      }
    } else if (currentStadiums.isNotEmpty) {
      await prefs.setStringList(seenStadiumsKey, currentStadiums.toList());
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final numFmt = NumberFormat('#,###');

    final bgGradient = isDark
        ? const [Color(0xFF090D16), Color(0xFF131A2A)]
        : const [Color(0xFFF9FAFC), Color(0xFFEEF2F8)];
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted =
        isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF64748B);
    final cardBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : const Color(0xFFE2E8F0);

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: bgGradient,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF38BDF8).withValues(alpha: 0.16)
                            : const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF38BDF8).withValues(alpha: 0.35)
                              : const Color(0xFFBAE6FD),
                        ),
                      ),
                      child: Text(
                        payload.kicker,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: isDark
                              ? const Color(0xFF38BDF8)
                              : teamColor,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onDismiss,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cardBg,
                          border: Border.all(color: cardBorder),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),

                // Center Content
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            teamColor,
                            Color.lerp(teamColor, const Color(0xFF0EA5E9), 0.5) ??
                                const Color(0xFF0EA5E9),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: teamColor.withValues(alpha: 0.32),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        payload.emoji,
                        style: const TextStyle(fontSize: 42),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      payload.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                        fontFamily: 'kbo',
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      payload.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: textMuted,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cardBorder),
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _StatCol(
                              value: '${payload.totalGames}경기',
                              label: '누적 직관',
                              valueColor: isDark ? Colors.white : teamColor,
                              labelColor: textMuted,
                            ),
                          ),
                          Expanded(
                            child: _StatCol(
                              value: '${payload.visitedStadiumCount}곳',
                              label: '방문 구장',
                              valueColor: isDark ? Colors.white : teamColor,
                              labelColor: textMuted,
                            ),
                          ),
                          Expanded(
                            child: _StatCol(
                              value: '${numFmt.format(payload.totalDistanceKm)}km',
                              label: '이동 거리',
                              valueColor: isDark ? Colors.white : teamColor,
                              labelColor: textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Bottom Actions
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: onViewRecap,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? Colors.white : teamColor,
                          foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          '지금 리캡 보러가기',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: onDismiss,
                      child: Text(
                        '나중에 볼게요',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textMuted,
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

class _StatCol extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;
  final Color labelColor;

  const _StatCol({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}
