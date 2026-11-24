
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_mobile/main.dart';

void main() {
  testWidgets('StudyFlow giris ekrani testi', (tester) async {
    await tester.pumpWidget(const StudyFlowApp());

    expect(find.text('StudyFlow'), findsOneWidget);
    expect(find.text('Hoş Geldin!'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
  });
}
