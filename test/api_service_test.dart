import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus/models/treino_model.dart';
import 'package:focus/service/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'login armazena bearer token e a página converte treinos da API',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'accessToken': 'session-token',
              'token_type': 'bearer',
              'user': {'id': 1, 'username': 'User', 'isGuest': false},
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 4,
                'name': 'Treino A',
                'kind': 'Musculação',
                'data': '2026-12-01T10:00:00Z',
                'durationMin': 45,
                'totalSets': 3,
                'exercises': [
                  {
                    'name': 'Supino',
                    'sets': 3,
                    'repetitions': 10,
                    'loadKg': 30,
                  },
                ],
              },
            ],
            'total': 1,
            'page': 2,
            'pageSize': 5,
            'hasMore': false,
          }),
          200,
        );
      });
      final api = ApiService(
        baseUrl: 'http://localhost:8000/api/v1',
        client: client,
      );

      await api.login('User', 'admin');
      final page = await api.loadWorkouts(page: 2, pageSize: 5);

      expect(requests[0].url.path, '/api/v1/auth/login');
      expect(requests[1].url.path, '/api/v1/workouts');
      expect(requests[1].url.queryParameters, {'page': '2', 'page_size': '5'});
      expect(requests[1].headers['Authorization'], 'Bearer session-token');
      expect(page.page, 2);
      expect(page.pageSize, 5);
      expect(page.items.single.nomeSessao, 'Treino A');
      expect(page.items.single.exercicios.single.cargaKg, 30);
    },
  );

  test('falha de API apresenta a mensagem do backend', () async {
    final api = ApiService(
      baseUrl: 'http://localhost:8000/api/v1/',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Sessão inválida ou expirada.'}),
          401,
        ),
      ),
    );

    await expectLater(
      api.login('User', 'wrong'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having(
              (error) => error.message,
              'message',
              'Sessão inválida ou expirada.',
            ),
      ),
    );
  });

  test('modelo envia novos treinos com os nomes de campo da API', () {
    final workout = Treino(
      nomeSessao: 'Treino B',
      tipo: 'Musculação',
      tempoTotalMinutos: 35,
      exercicios: [
        Exercicio(nome: 'Agachamento', series: 3, cargaKg: 20, repeticoes: 8),
      ],
    );

    expect(workout.toJson(), {
      'name': 'Treino B',
      'kind': 'Musculação',
      'durationMin': 35,
      'exercises': [
        {'name': 'Agachamento', 'sets': 3, 'loadKg': 20, 'repetitions': 8},
      ],
    });
  });
}
