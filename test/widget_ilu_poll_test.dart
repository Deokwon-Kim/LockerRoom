import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/widgets/ilu_shared_poll_text.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

void main() {
  group('IluSharedPollText 위젯 테스트', () {
    testWidgets('일반 텍스트를 그대로 렌더링한다', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const IluSharedPollText(
            rawText: '오늘 잠실 직관 다녀왔어요!',
          ),
        ),
      );

      expect(find.text('오늘 잠실 직관 다녀왔어요!'), findsOneWidget);
    });

    testWidgets('하단 해시태그 칩과 중복되는 해시태그 줄을 제거한다', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const IluSharedPollText(
            rawText: '95점 받았어요!\n\n#구단모의고사 #두산',
            stripHashtags: ['구단모의고사', '두산'],
          ),
        ),
      );

      expect(find.text('95점 받았어요!'), findsOneWidget);
      expect(find.text('#구단모의고사 #두산'), findsNothing);
    });

    testWidgets('오늘의 투표 공유 텍스트를 투표 카드로 파싱해 렌더링한다', (tester) async {
      const samplePoll =
          '먹산다운 선택\n\n'
          '📊 오늘의 투표 (2명 참여)\n'
          '"원정 직관 갈 때 가장 설레는 건?"\n'
          'A. 타 구장 맛집 탐방 (100%) / B. 원정석 떼창 응원 (0%)\n'
          '내 선택: A. 타 구장 맛집 탐방\n\n'
          '#오늘의투표';

      await tester.pumpWidget(
        _wrap(
          const IluSharedPollText(
            rawText: samplePoll,
            stripHashtags: ['오늘의투표'],
          ),
        ),
      );

      expect(find.text('먹산다운 선택'), findsOneWidget);
      expect(find.textContaining('원정 직관 갈 때 가장 설레는 건?'), findsOneWidget);
      expect(find.textContaining('타 구장 맛집 탐방'), findsWidgets);
      expect(find.textContaining('원정석 떼창 응원'), findsWidgets);
      // raw 해시태그 줄 중복 제거 확인
      expect(find.text('#오늘의투표'), findsNothing);
    });

    testWidgets('작은 화면(375x667)에서도 투표 카드가 오버플로 없이 렌더링된다', (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const samplePoll =
          '📊 오늘의 투표 (12명 참여)\n'
          '"오늘 경기 승부처는 어디일까요?"\n'
          'A. 선발 투수의 5회 위기 관리 (60%) / B. 클린업의 8회 결승타 (40%)';

      await tester.pumpWidget(
        _wrap(const IluSharedPollText(rawText: samplePoll)),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
