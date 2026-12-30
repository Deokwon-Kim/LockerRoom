import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/provider/bottom_tab_bar_provider.dart';
import 'package:lockerroom/provider/tab_provider.dart';
import 'package:lockerroom/provider/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TabProvider 테스트', () {
    test('초기 인덱스는 0이고 변경 시에만 notifyListeners를 호출한다', () {
      final provider = TabProvider();
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);

      expect(provider.selectedIndex, 0);

      provider.setSelectedIndex(0);
      expect(notifyCount, 0);

      provider.setSelectedIndex(2);
      expect(provider.selectedIndex, 2);
      expect(notifyCount, 1);

      provider.setSelectedIndex(2, force: true);
      expect(provider.selectedIndex, 2);
      expect(notifyCount, 2);
    });
  });

  group('BottomTabBarProvider 테스트', () {
    test('홈(0)에서 시작해 각 탭(1~4)으로 이동 시 상태가 갱신된다', () {
      final provider = BottomTabBarProvider();
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);

      expect(provider.selectedIndex, 0);
      for (int i = 1; i <= 4; i++) {
        provider.setIndex(i);
        expect(provider.selectedIndex, i);
      }
      expect(notifyCount, 4);
    });
  });

  group('ThemeProvider 테스트', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('저장값이 없으면 기본 라이트 모드로 로드된다', () async {
      final provider = ThemeProvider();
      expect(provider.isLoaded, isFalse);

      await provider.load();
      expect(provider.isLoaded, isTrue);
      expect(provider.themeMode, ThemeMode.light);
      expect(provider.isDarkMode, isFalse);
    });

    test('다크모드 토글 시 SharedPreferences에 영구 저장되고 재로드된다', () async {
      final provider = ThemeProvider();
      await provider.load();

      await provider.toggleDarkMode(true);
      expect(provider.isDarkMode, isTrue);
      expect(provider.themeMode, ThemeMode.dark);

      final reloaded = ThemeProvider();
      await reloaded.load();
      expect(reloaded.isDarkMode, isTrue);
    });

    test('동일 ThemeMode로 setThemeMode 호출 시 중복 알림이 발생하지 않는다', () async {
      final provider = ThemeProvider();
      await provider.load();
      int notifyCount = 0;
      provider.addListener(() => notifyCount++);

      await provider.setThemeMode(ThemeMode.light);
      expect(notifyCount, 0);

      await provider.setThemeMode(ThemeMode.dark);
      expect(notifyCount, 1);
    });
  });

  group('페이지 이동 및 Navigator 스택 안전성 테스트', () {
    testWidgets('push 후 pop 시 이전 화면으로 정상 복귀하고 루트에서 canPop은 false다', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  Text('canPop:${Navigator.canPop(context)}'),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (detailCtx) => Scaffold(
                            appBar: AppBar(
                              leading: IconButton(
                                icon: const Icon(Icons.arrow_back),
                                onPressed: () {
                                  if (Navigator.canPop(detailCtx)) {
                                    Navigator.pop(detailCtx);
                                  }
                                },
                              ),
                              title: const Text('상세 페이지'),
                            ),
                            body: const Text('상세 내용'),
                          ),
                        ),
                      );
                    },
                    child: const Text('상세 이동'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('canPop:false'), findsOneWidget);

      await tester.tap(find.text('상세 이동'));
      await tester.pumpAndSettle();
      expect(find.text('상세 페이지'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('상세 이동'), findsOneWidget);
      expect(find.text('상세 페이지'), findsNothing);
    });
  });
}
