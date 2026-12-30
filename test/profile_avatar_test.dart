import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';

void main() {
  group('IluInitialAvatar 로직 테스트', () {
    test('initialFor는 첫 글자를 추출하고 영문은 대문자, 빈 값은 ?를 반환한다', () {
      expect(IluInitialAvatar.initialFor('두산팬민지'), '두');
      expect(IluInitialAvatar.initialFor('  김택연'), '김');
      expect(IluInitialAvatar.initialFor('baseball'), 'B');
      expect(IluInitialAvatar.initialFor(''), '?');
      expect(IluInitialAvatar.initialFor('   '), '?');
    });

    test('paletteFor는 구단 컬러 지정 시 12% 배경과 해당 전경색을 반환한다', () {
      const teamColor = Color(0xFF131230);
      final palette = IluInitialAvatar.paletteFor('민지', teamColor: teamColor);

      expect(palette.fg, teamColor);
      expect(palette.bg, teamColor.withValues(alpha: 0.12));
    });

    test('paletteFor는 같은 시드 문자열에 대해 항상 동일한 팔레트를 반환한다', () {
      final p1 = IluInitialAvatar.paletteFor('두산');
      final p2 = IluInitialAvatar.paletteFor('두산');
      expect(p1.bg, p2.bg);
      expect(p1.fg, p2.fg);
    });
  });

  group('IluInitialAvatar 위젯 테스트', () {
    testWidgets('지정된 사이즈와 이니셜 문자를 원형 컨테이너에 렌더링한다', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: IluInitialAvatar(
                name: '김택연',
                size: 40,
                teamColor: Color(0xFF131230),
              ),
            ),
          ),
        ),
      );

      expect(find.text('김'), findsOneWidget);
      final container = tester.widget<Container>(find.byType(Container));
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
    });

    testWidgets('프로필 편집 바텀시트 미리보기 스타일의 원형 아바타와 닉네임이 정상 표시된다', (tester) async {
      const teamColor = Color(0xFF131230);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: teamColor, width: 2),
                  ),
                  child: const ClipOval(
                    child: IluInitialAvatar(
                      name: '민지',
                      size: 56,
                      teamColor: teamColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('두산팬민지'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('민'), findsOneWidget);
      expect(find.text('두산팬민지'), findsOneWidget);
    });
  });
}
