import 'dart:async';
import 'dart:convert';

import 'package:focus/config/api_config.dart';
import 'package:focus/models/treino_model.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class PaginaTreinos {
  final List<Treino> items;
  final int total;
  final int page;
  final int pageSize;
  final bool hasMore;

  const PaginaTreinos({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.hasMore,
  });

  factory PaginaTreinos.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const ApiException(
        'A resposta do servidor não contém a lista de treinos.',
      );
    }
    return PaginaTreinos(
      items: rawItems.map((item) {
        if (item is! Map) {
          throw const ApiException('O servidor retornou um treino inválido.');
        }
        return Treino.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      total: _readInt(json['total']),
      page: _readInt(json['page']),
      pageSize: _readInt(json['pageSize']),
      hasMore: json['hasMore'] == true,
    );
  }
}

class ResumoDashboard {
  final int tempoTotalMinutos;
  final int seriesTotais;
  final int dias;

  const ResumoDashboard({
    required this.tempoTotalMinutos,
    required this.seriesTotais,
    required this.dias,
  });

  factory ResumoDashboard.fromJson(Map<String, dynamic> json) {
    return ResumoDashboard(
      tempoTotalMinutos: _readInt(json['durationMin']),
      seriesTotais: _readInt(json['totalSets']),
      dias: _readInt(json['days']),
    );
  }
}

class PontoProgresso {
  final int id;
  final String nomeTreino;
  final String data;
  final int cargaKg;
  final int repeticoes;

  const PontoProgresso({
    required this.id,
    required this.nomeTreino,
    required this.data,
    required this.cargaKg,
    required this.repeticoes,
  });

  factory PontoProgresso.fromJson(Map<String, dynamic> json) {
    return PontoProgresso(
      id: _readInt(json['id']),
      nomeTreino: (json['workoutName'] ?? '').toString(),
      data: (json['data'] ?? '').toString(),
      cargaKg: _readInt(json['loadKg']),
      repeticoes: _readInt(json['repetitions']),
    );
  }
}

int _readInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class ApiService {
  static final ApiService instance = ApiService();

  final Uri _baseUri;
  final http.Client _client;
  String? _accessToken;

  ApiService({String? baseUrl, http.Client? client})
    : _baseUri = _withTrailingSlash(Uri.parse(baseUrl ?? apiBaseUrl)),
      _client = client ?? http.Client();

  static Uri _withTrailingSlash(Uri uri) {
    if (uri.path.endsWith('/')) return uri;
    return uri.replace(path: '${uri.path}/');
  }

  Future<void> login(String username, String password) async {
    final response = await _request(
      'auth/login',
      method: 'POST',
      body: {'username': username, 'password': password},
      authenticated: false,
    );
    _setSession(response);
  }

  Future<void> loginAsGuest() async {
    final response = await _request(
      'auth/guest',
      method: 'POST',
      authenticated: false,
    );
    _setSession(response);
  }

  void _setSession(Map<String, dynamic> response) {
    final token = response['accessToken'];
    if (token is! String || token.isEmpty) {
      throw const ApiException('O servidor não retornou uma sessão válida.');
    }
    _accessToken = token;
  }

  Future<void> logout() async {
    if (_accessToken == null) return;
    try {
      await _request('auth/logout', method: 'POST');
    } finally {
      _accessToken = null;
    }
  }

  Future<PaginaTreinos> loadWorkouts({int page = 1, int pageSize = 20}) async {
    final response = await _request(
      'workouts',
      query: {'page': '$page', 'page_size': '$pageSize'},
    );
    return PaginaTreinos.fromJson(response);
  }

  Future<Treino> createWorkout(Treino workout) async {
    final response = await _request(
      'workouts',
      method: 'POST',
      body: workout.toJson(),
    );
    return Treino.fromJson(response);
  }

  Future<ResumoDashboard> loadDashboardSummary({int days = 7}) async {
    final response = await _request(
      'dashboard/summary',
      query: {'days': '$days'},
    );
    return ResumoDashboard.fromJson(response);
  }

  Future<PaginaTreinos> loadDashboardActivities({
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await _request(
      'dashboard/activities',
      query: {'page': '$page', 'page_size': '$pageSize'},
    );
    return PaginaTreinos.fromJson(response);
  }

  Future<List<String>> loadProgressExercises() async {
    final response = await _request('dashboard/progress/exercises');
    final items = response['items'];
    if (items is! List || items.any((item) => item is! String)) {
      throw const ApiException(
        'A resposta do servidor não contém a lista de exercícios.',
      );
    }
    return items.cast<String>();
  }

  Future<PaginaProgresso> loadExerciseProgress(
    String exerciseName, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await _request(
      'dashboard/progress',
      query: {
        'exercise_name': exerciseName,
        'page': '$page',
        'page_size': '$pageSize',
      },
    );
    return PaginaProgresso.fromJson(response);
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, String>? query,
    Map<String, Object?>? body,
    bool authenticated = true,
  }) async {
    if (authenticated && _accessToken == null) {
      throw const ApiException('Entre na sua conta para continuar.');
    }

    final uri = _baseUri.resolve(path).replace(queryParameters: query);
    final request = http.Request(method, uri);
    request.headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (authenticated) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }

    late final http.Response response;
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 15));
      response = await http.Response.fromStream(streamed);
    } on http.ClientException catch (error) {
      throw ApiException(
        'Não foi possível conectar ao servidor: ${error.message}',
      );
    } on TimeoutException {
      throw const ApiException(
        'O servidor demorou para responder. Tente novamente.',
      );
    }

    Map<String, dynamic> payload = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          payload = Map<String, dynamic>.from(decoded);
        } else {
          throw _unexpectedResponse(response, uri);
        }
      } on FormatException {
        throw _unexpectedResponse(response, uri);
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = payload['detail'];
      final message = detail is String
          ? detail
          : 'A solicitação não foi concluída.';
      throw ApiException(message, statusCode: response.statusCode);
    }
    return payload;
  }

  ApiException _unexpectedResponse(http.Response response, Uri uri) {
    final contentType =
        response.headers['content-type']?.split(';').first ?? 'desconhecido';
    return ApiException(
      'A resposta da API não está no formato esperado '
      '(HTTP ${response.statusCode}, $contentType). '
      'O servidor em ${uri.host}:${uri.port} não retornou JSON. '
      'Confira se API_BASE_URL aponta para a API do Focus.',
      statusCode: response.statusCode,
    );
  }
}

class PaginaProgresso {
  final List<PontoProgresso> items;
  final int total;
  final int page;
  final int pageSize;
  final bool hasMore;

  const PaginaProgresso({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.hasMore,
  });

  factory PaginaProgresso.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const ApiException(
        'A resposta do servidor não contém o histórico do exercício.',
      );
    }
    return PaginaProgresso(
      items: rawItems.map((item) {
        if (item is! Map) {
          throw const ApiException('O servidor retornou um registro inválido.');
        }
        return PontoProgresso.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      total: _readInt(json['total']),
      page: _readInt(json['page']),
      pageSize: _readInt(json['pageSize']),
      hasMore: json['hasMore'] == true,
    );
  }
}
