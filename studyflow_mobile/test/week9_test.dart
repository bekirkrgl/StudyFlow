import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_mobile/main.dart';
import 'package:studyflow_mobile/api_service.dart';

void main() {
  tearDown(AppSession.clear);

  testWidgets('Form değişince şifre yeniden gizlenir', (tester) async {
    await tester.pumpWidget(const StudyFlowApp());
    final eye = find.byIcon(Icons.visibility_off);
    await tester.ensureVisible(eye);
    await tester.tap(eye);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility), findsOneWidget);
    final toggle = find.text('Hesabın yok mu? Kayıt Ol');
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
        isTrue);
  });

  testWidgets('Çıkış oturumu temizler ve giriş ekranına döner', (tester) async {
    AppSession.role = 'Student';
    AppSession.token = 'widget-test';
    AppSession.fullName = 'Deneme';
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();
    expect(AppSession.token, isNull);
    expect(AppSession.role, isEmpty);
    expect(AppSession.fullName, isEmpty);
    expect(find.text('Hoş Geldin!'), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });
}
