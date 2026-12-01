import 'package:flutter_test/flutter_test.dart';
import 'package:focus/main.dart';

void main() {
  testWidgets('exibe o formulário de acesso do Focus', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Nome'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Entrar sem Login'), findsOneWidget);
  });
}
