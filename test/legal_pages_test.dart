import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/page/legal/privacy_policy_page.dart';
import 'package:lockerroom/page/legal/terms_of_service_page.dart';

void main() {
  testWidgets('PrivacyPolicyPage가 예외 없이 모든 섹션과 보호 조치 박스를 렌더링한다', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PrivacyPolicyPage()),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('개인정보 처리방침'), findsWidgets);
    expect(find.text('6. 개인정보 보호 조치'), findsOneWidget);
    expect(find.text('9. 문의처'), findsOneWidget);
  });

  testWidgets('TermsOfServicePage가 예외 없이 모든 조항과 금지 행위·중요 안내 박스를 렌더링한다', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: TermsOfServicePage()),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('이용약관'), findsOneWidget);
    expect(find.text('제3조 금지 행위'), findsOneWidget);
    expect(find.text('중요 안내'), findsOneWidget);
  });
}
