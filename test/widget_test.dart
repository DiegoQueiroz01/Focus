import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus/main.dart';
import 'package:focus/views/dashboard_screen.dart';
import 'package:focus/views/progress_chart.dart';
import 'package:focus/views/treinos_screen.dart';

void main() {
  testWidgets('exibe o formulário de acesso do Focus', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Nome'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Entrar sem Login'), findsOneWidget);
    final loginButton = tester.getRect(
      find.widgetWithText(FilledButton, 'Entrar'),
    );
    final guestButton = tester.getRect(
      find.widgetWithText(TextButton, 'Entrar sem Login'),
    );
    expect(guestButton.top, greaterThan(loginButton.bottom));
  });

  testWidgets('dashboard sai do carregamento e mostra erro sem sessão', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Entre na sua conta para continuar.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('lista de treinos sai do carregamento e mostra erro sem sessão', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TreinoScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Entre na sua conta para continuar.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('gráfico renderiza histórico de carga sem erros', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProgressChart(
            title: 'Carga',
            unit: ' kg',
            color: Colors.blue,
            values: [20, 25, 30],
            firstLabel: '01/12/2026',
            lastLabel: '03/12/2026',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Carga'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
