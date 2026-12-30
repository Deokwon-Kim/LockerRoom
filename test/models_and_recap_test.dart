import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/utils/intuition_recap_calculator.dart';

void main() {
  group('PostModel.copyWith 테스트', () {
    test('필수 불변 필드(id, userId, createdAt)는 유지하고 지정 필드만 갱신한다', () {
      final createdAt = DateTime(2026, 5, 1, 18, 30);
      final original = PostModel(
        id: 'post_1',
        text: '초안',
        mediaUrls: const ['https://example.com/1.jpg'],
        userId: 'user_1',
        createdAt: createdAt,
        likesCount: 3,
        viewCount: 10,
        userNickName: '민지',
        userName: '민지',
        likedBy: const ['u2'],
      );

      final updated = original.copyWith(
        text: '수정됨',
        likesCount: 4,
        likedBy: const ['u2', 'u3'],
      );

      expect(updated.id, 'post_1');
      expect(updated.userId, 'user_1');
      expect(updated.createdAt, createdAt);
      expect(updated.text, '수정됨');
      expect(updated.likesCount, 4);
      expect(updated.likedBy, ['u2', 'u3']);
      expect(updated.mediaUrls, ['https://example.com/1.jpg']);
    });
  });

  group('IntuitionRecapData 구장 메타데이터 및 정규화 테스트', () {
    test('모든 구장 메타데이터의 키와 code가 일치하고 위경도가 유효하다', () {
      for (final entry in IntuitionRecapData.stadiums.entries) {
        expect(entry.key, entry.value.code);
        expect(entry.value.displayName.trim(), isNotEmpty);
        expect(entry.value.lat, inInclusiveRange(-90.0, 90.0));
        expect(entry.value.lng, inInclusiveRange(-180.0, 180.0));
      }
    });

    test('normalizeStadium은 KBO 및 일본 주요 구장 명칭을 정확히 매핑한다', () {
      expect(IntuitionRecapData.normalizeStadium('서울 잠실야구장'), '잠실');
      expect(IntuitionRecapData.normalizeStadium('고척 스카이돔'), '고척');
      expect(IntuitionRecapData.normalizeStadium('인천 SSG 랜더스필드'), '문학');
      expect(IntuitionRecapData.normalizeStadium('수원 KT 위즈파크'), '수원');
      expect(IntuitionRecapData.normalizeStadium('대전 한화생명 볼파크'), '대전');
      expect(IntuitionRecapData.normalizeStadium('대구 삼성 라이온즈 파크'), '대구');
      expect(IntuitionRecapData.normalizeStadium('광주-기아 챔피언스 필드'), '광주');
      expect(IntuitionRecapData.normalizeStadium('사직야구장'), '사직');
      expect(IntuitionRecapData.normalizeStadium('창원 NC 파크'), '창원');
      expect(IntuitionRecapData.normalizeStadium('Tokyo Dome'), '도쿄돔');
      expect(IntuitionRecapData.normalizeStadium('알 수 없는 곳'), isNull);
    });

    test('isCrossSeaStep은 한-일 이동 스텝만 true를 반환한다', () {
      const domestic = RecapStep(
        index: 1,
        stadiumCode: '사직',
        stadiumDisplayName: '사직야구장',
        prevStadiumCode: '잠실',
        stepDistanceKm: 325,
        cumulativeDistanceKm: 325,
        date: '2026-06-01',
        oppTeam: '롯데',
        result: '승',
      );
      const crossSea = RecapStep(
        index: 2,
        stadiumCode: '도쿄돔',
        stadiumDisplayName: '도쿄돔',
        prevStadiumCode: '잠실',
        stepDistanceKm: 1150,
        cumulativeDistanceKm: 1475,
        date: '2026-11-01',
        oppTeam: '일본',
        result: '승',
      );
      expect(IntuitionRecapData.isCrossSeaStep(domestic), isFalse);
      expect(IntuitionRecapData.isCrossSeaStep(crossSea), isTrue);
    });

    test('resolveTimeline은 빈 리스트와 진행률 경계값(0, 1)을 안전하게 처리한다', () {
      expect(
        IntuitionRecapData.resolveTimeline(const [], 0.5),
        (activeIndex: 0, stepFraction: 0.0),
      );

      const steps = [
        RecapStep(
          index: 0,
          stadiumCode: '잠실',
          stadiumDisplayName: '잠실야구장',
          prevStadiumCode: null,
          stepDistanceKm: 0,
          cumulativeDistanceKm: 0,
          date: '2026-04-01',
          oppTeam: 'LG',
          result: '승',
        ),
        RecapStep(
          index: 1,
          stadiumCode: '대전',
          stadiumDisplayName: '대전 한화생명 볼파크',
          prevStadiumCode: '잠실',
          stepDistanceKm: 140,
          cumulativeDistanceKm: 140,
          date: '2026-04-10',
          oppTeam: '한화',
          result: '패',
        ),
      ];

      expect(
        IntuitionRecapData.resolveTimeline(steps, 1.0),
        (activeIndex: 1, stepFraction: 1.0),
      );
      final mid = IntuitionRecapData.resolveTimeline(steps, 0.5);
      expect(mid.activeIndex, inInclusiveRange(0, 1));
      expect(mid.stepFraction, inInclusiveRange(0.0, 1.0));
    });
  });
}
