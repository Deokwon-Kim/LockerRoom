import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/page/quiz/widgets/mock_exam_share_sheet.dart';

void main() {
  group('모의고사 성적표 시트 & 뒤로가기 네비게이션 안전성 테스트', () {
    testWidgets('성적표 공유 시트 닫기(X) 시 시트만 닫히고 이전 화면이 유지된다', (tester) async {
      bool sheetClosed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () async {
                    await showMockExamShareSheet(
                      context,
                      teamName: '두산베어스',
                      teamColor: const Color(0xFF131230),
                      nickname: '테스터',
                      score: 92,
                      correct: 18,
                      total: 19,
                      grade: '1등급',
                      elapsedMs: 42000,
                      submittedAt: DateTime(2026, 12, 30),
                    );
                    sheetClosed = true;
                  },
                  child: const Text('성적표 열기'),
                ),
              ),
            ),
          ),
        ),
      );

      // 성적표 시트 오픈
      await tester.tap(find.text('성적표 열기'));
      await tester.pumpAndSettle();
      expect(find.text('성적표 공유하기'), findsOneWidget);

      // X 닫기 버튼 탭
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // 시트만 닫히고 아래 화면('성적표 열기')은 그대로 남아 있어야 함
      expect(sheetClosed, isTrue);
      expect(find.text('성적표 공유하기'), findsNothing);
      expect(find.text('성적표 열기'), findsOneWidget);
    });

    testWidgets('성적표 시트를 닫은 뒤 이전 화면에서 뒤로가기 해도 스택이 정상적으로 동작한다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(
                            leading: IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new),
                              onPressed: () {
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                }
                              },
                            ),
                            title: const Text('나의 타격 기록'),
                          ),
                          body: Builder(
                            builder: (innerCtx) => Center(
                              child: ElevatedButton(
                                onPressed: () => showMockExamShareSheet(
                                  innerCtx,
                                  teamName: '두산베어스',
                                  teamColor: const Color(0xFF131230),
                                  nickname: '테스터',
                                  score: 92,
                                  correct: 18,
                                  total: 19,
                                  grade: '1등급',
                                  elapsedMs: 42000,
                                  submittedAt: DateTime(2026, 12, 30),
                                ),
                                child: const Text('최근 결과 탭'),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('홈'),
                ),
              ),
            ),
          ),
        ),
      );

      // 홈 -> 기록 탭
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(find.text('나의 타격 기록'), findsOneWidget);

      // 최근 결과 탭 -> 성적표 시트 열기
      await tester.tap(find.text('최근 결과 탭'));
      await tester.pumpAndSettle();
      expect(find.text('성적표 공유하기'), findsOneWidget);

      // 시트 닫기(X)
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('나의 타격 기록'), findsOneWidget);

      // 뒤로가기 버튼 탭 -> 검은 화면이 아니라 '홈'으로 돌아와야 함
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      expect(find.text('홈'), findsOneWidget);
    });

    testWidgets('루트 라우트 상태에서 뒤로가기 시 canPop 가드가 검은 화면을 방지한다', (tester) async {
      bool fallbackCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new),
                onPressed: () {
                  // QuizRecordPage와 동일한 안전 가드 패턴 검증
                  if (Navigator.canPop(tester.element(find.byType(AppBar)))) {
                    Navigator.pop(tester.element(find.byType(AppBar)));
                  } else {
                    fallbackCalled = true;
                  }
                },
              ),
              title: const Text('루트 기록 화면'),
            ),
            body: const Center(child: Text('본문')),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      // 스택이 비어 검은 화면이 되지 않고 홈 복귀 폴백이 실행돼야 함
      expect(fallbackCalled, isTrue);
      expect(find.text('루트 기록 화면'), findsOneWidget);
    });
  });
}
