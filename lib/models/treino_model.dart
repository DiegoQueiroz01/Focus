class Exercicio {
  String nome;
  int series;
  int cargaKg;
  int repeticoes;

  Exercicio({
    required this.nome,
    required this.series,
    this.cargaKg = 0,
    this.repeticoes = 0,
  });

  factory Exercicio.fromJson(Map<String, dynamic> json) {
    return Exercicio(
      nome: (json['name'] ?? json['nome'] ?? '').toString(),
      series: ((json['sets'] ?? json['series']) as num? ?? 0).toInt(),
      cargaKg: ((json['loadKg'] ?? json['cargaKg']) as num? ?? 0).toInt(),
      repeticoes: ((json['repetitions'] ?? json['repeticoes']) as num? ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': nome,
    'sets': series,
    'loadKg': cargaKg,
    'repetitions': repeticoes,
  };
}

class Treino {
  String id;
  String nomeSessao;
  String tipo;
  String data;
  int tempoTotalMinutos;
  int seriesTotais;
  List<Exercicio> exercicios;

  Treino({
    this.id = '',
    required this.nomeSessao,
    this.tipo = 'Musculação',
    this.data = 'Hoje',
    this.tempoTotalMinutos = 0,
    this.seriesTotais = 0,
    required this.exercicios,
  });

  factory Treino.fromJson(Map<String, dynamic> json) {
    var list = json['exercises'] as List? ?? json['exercicios'] as List? ?? [];
    List<Exercicio> exerciciosList = list.map((i) => Exercicio.fromJson(i)).toList();

    String nome = (json['name'] ?? json['nomeSessao'] ?? json['sessao'] ?? json['nome'] ?? 'Treino Sem Nome').toString();

    return Treino(
      id: (json['id'] ?? '').toString(),
      nomeSessao: nome.isEmpty ? 'Treino Sem Nome' : nome,
      tipo: (json['kind'] ?? json['tipo'] ?? 'Musculação').toString(),
      data: (json['data'] ?? json['createdAt'] ?? '').toString(),
      tempoTotalMinutos: ((json['durationMin'] ?? json['tempoTotalMinutos']) as num? ?? 0).toInt(),
      seriesTotais: ((json['totalSets'] ?? json['seriesTotais']) as num? ?? 0).toInt(),
      exercicios: exerciciosList,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': nomeSessao,
    'kind': tipo,
    'durationMin': tempoTotalMinutos,
    'exercises': exercicios.map((exercicio) => exercicio.toJson()).toList(),
  };
}