import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_mobile/main.dart';
import 'package:studyflow_mobile/study_rules.dart';
import 'package:studyflow_mobile/api_service.dart';
import 'package:studyflow_mobile/pages/courses_page.dart';

void main() {
  tearDown(AppSession.clear);
  test('Pazartesi-pazar aralığı yıl değişiminde korunur', () {
    final day = DateTime(2027, 1, 1);
    for (final iso in ['2026-12-28', '2027-01-03']) {
      expect(matchesPlan(iso, day, PlanRange.week), isTrue);
    }
    for (final iso in ['2026-12-27', '2027-01-04']) {
      expect(matchesPlan(iso, day, PlanRange.week), isFalse);
    }
    expect(matchesPlan('2027-01-01', day, PlanRange.day), isTrue);
    expect(matchesPlan('2027-01-02', day, PlanRange.day), isFalse);
  });
  test('Oturum süresi saniye hassasiyetinde hesaplanır', () {
    const start = '2026-12-01T23:59:55';
    expect(sessionLength(start, '2026-12-02T00:00:07Z'), '00:00:12');
    expect(sessionLength(start, '2026-12-02T04:00:00+03:00'), '01:00:05');
    expect(sessionLength(start, start), 'Süre bilinmiyor');
    expect(sessionLength(null, null), 'Süre bilinmiyor');
  });
  for (final size in [const Size(320, 568), const Size(800, 1280)]) {
    testWidgets('Giriş ve kayıt formu $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const StudyFlowApp());
      final toggle = find.text('Hesabın yok mu? Kayıt Ol');
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('Hesap Oluştur'), findsOneWidget);
      final save = find.widgetWithText(FilledButton, 'Kayıt Ol');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      for (final msg in ['Ad soyad gerekli.', 'Geçerli e-posta gir.',
        'En az 8 karakter gir.']) {
        expect(find.text(msg), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Boşluk içeren ders adı kaydedilmez', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CourseFormPage()));
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Ders adı boş olamaz.'), findsOneWidget);
  });
  for (final role in ['Admin', 'Student']) {
    testWidgets('Ana menü rol kontrolü $role', (tester) async {
      AppSession.role = role;
      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      expect(find.text('Yönetim Paneli'),
          role == 'Admin' ? findsOneWidget : findsNothing);
      expect(find.text('Derslerim'),
          role == 'Student' ? findsOneWidget : findsNothing);
    });
  }
}
