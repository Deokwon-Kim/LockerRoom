import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/utils/quiz_season_utils.dart';
import 'package:lockerroom/utils/quiz_tier_utils.dart';

void main() {
  group('QuizTierUtils 타격 티어 계산', () {
    test('안타 수 경계값에 따라 정확한 티어를 반환한다', () {
      expect(QuizTierUtils.getTierByBattingStats(0), 'ROOKIE');
      expect(QuizTierUtils.getTierByBattingStats(14), 'ROOKIE');
      expect(QuizTierUtils.getTierByBattingStats(15), 'MINOR');
      expect(QuizTierUtils.getTierByBattingStats(44), 'MINOR');
      expect(QuizTierUtils.getTierByBattingStats(45), 'MAJOR');
      expect(QuizTierUtils.getTierByBattingStats(89), 'MAJOR');
      expect(QuizTierUtils.getTierByBattingStats(90), 'ALL-STAR');
      expect(QuizTierUtils.getTierByBattingStats(149), 'ALL-STAR');
      expect(QuizTierUtils.getTierByBattingStats(150), 'MVP');
      expect(QuizTierUtils.getTierByBattingStats(219), 'MVP');
      expect(QuizTierUtils.getTierByBattingStats(220), 'LEGEND');
      expect(QuizTierUtils.getTierByBattingStats(500), 'LEGEND');
    });

    test('tierRankIndex와 진행률 메시지가 정확하다', () {
      expect(QuizTierUtils.tierRankIndex('ROOKIE'), 0);
      expect(QuizTierUtils.tierRankIndex('LEGEND'), 5);
      expect(QuizTierUtils.tierRankIndex('UNKNOWN'), 0);

      final rookie = QuizTierUtils.getBattingTierProgress(10, 0.300);
      expect(rookie.currentTier, 'ROOKIE');
      expect(rookie.nextTier, 'MINOR');
      expect(rookie.remainingHits, 5);
      expect(rookie.progress, closeTo(10 / 15, 0.001));

      final legend = QuizTierUtils.getBattingTierProgress(250, 0.500);
      expect(legend.currentTier, 'LEGEND');
      expect(legend.nextTier, isEmpty);
      expect(legend.progress, 1.0);
      expect(legend.statusMessage, '최고 티어 LEGEND 달성!');
    });
  });

  group('QuizSeasonUtils 시즌 ID · 라벨', () {
    test('2026년 5~11월은 전반기/후반기, 12월 이후는 월간 1시즌 ID를 반환한다', () {
      expect(QuizSeasonUtils.getSeasonIdFromDate(DateTime(2026, 4, 15)), '2026_04');
      expect(QuizSeasonUtils.getSeasonIdFromDate(DateTime(2026, 5, 10)), '2026_05_1');
      expect(QuizSeasonUtils.getSeasonIdFromDate(DateTime(2026, 5, 20)), '2026_05_2');
      expect(QuizSeasonUtils.getSeasonIdFromDate(DateTime(2026, 12, 1)), '2026_12');
      expect(QuizSeasonUtils.getSeasonIdFromDate(DateTime(2027, 1, 15)), '2027_01');
    });

    test('시즌 라벨과 전환 기간(매월 1~3일) 판별이 정확하다', () {
      expect(QuizSeasonUtils.getSeasonLabel('2026_06_1'), '2026년 6월 전반기 시즌');
      expect(QuizSeasonUtils.getSeasonLabel('2026_11_2'), '2026년 11월 시즌');
      expect(QuizSeasonUtils.getSeasonLabel('2026_12'), '2026년 12월 시즌');

      expect(QuizSeasonUtils.isWithinSeasonTransitionWindow(DateTime(2026, 12, 1)), isTrue);
      expect(QuizSeasonUtils.isWithinSeasonTransitionWindow(DateTime(2026, 12, 3)), isTrue);
      expect(QuizSeasonUtils.isWithinSeasonTransitionWindow(DateTime(2026, 12, 4)), isFalse);
    });
  });
}
