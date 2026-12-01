import 'package:flutter/material.dart';
import 'package:focus/models/treino_model.dart';
import 'package:focus/service/api_service.dart';
import 'package:focus/views/login_screen.dart';
import 'package:focus/views/progress_chart.dart';
import 'package:focus/views/treinos_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<PainelResumoState> _dashboardKey =
      GlobalKey<PainelResumoState>();
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    if (index == 0) _dashboardKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          PainelResumo(key: _dashboardKey),
          const TreinoScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _selectTab,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Treinos'),
        ],
      ),
    );
  }
}

class PainelResumo extends StatefulWidget {
  const PainelResumo({super.key});

  @override
  State<PainelResumo> createState() => PainelResumoState();
}

class PainelResumoState extends State<PainelResumo> {
  final ScrollController _scrollController = ScrollController();
  final List<Treino> _activities = [];
  final List<String> _progressExercises = [];
  final List<PontoProgresso> _progressPoints = [];
  ResumoDashboard? _summary;
  String? _selectedProgressExercise;
  bool _loading = false;
  bool _loadingProgress = false;
  bool _loadingMoreProgress = false;
  bool _progressHasMore = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  String? _progressError;
  String? _progressMoreError;
  String? _loadingMoreError;
  int _nextPage = 1;
  int _nextProgressPage = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> refresh() => _loadFirstPage();

  void _onScroll() {
    if (_scrollController.position.extentAfter < 300) _loadNextPage();
  }

  Future<void> _loadFirstPage() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _loadingMoreError = null;
    });
    try {
      final summary = await ApiService.instance.loadDashboardSummary();
      final page = await ApiService.instance.loadDashboardActivities();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _activities
          ..clear()
          ..addAll(page.items);
        _hasMore = page.hasMore;
        _nextPage = page.page + 1;
        _progressExercises.clear();
        _selectedProgressExercise = null;
        _progressPoints.clear();
        _progressHasMore = false;
        _nextProgressPage = 1;
        _loadingProgress = false;
        _progressMoreError = null;
        _loading = false;
        _progressError = null;
      });
      try {
        final progressExercises = await ApiService.instance
            .loadProgressExercises();
        if (!mounted) return;
        setState(() {
          _progressExercises
            ..clear()
            ..addAll(progressExercises);
          _selectedProgressExercise = progressExercises.isEmpty
              ? null
              : progressExercises.first;
          _loadingProgress = _selectedProgressExercise != null;
        });
        if (_selectedProgressExercise != null) {
          await _loadProgressPage(reset: true);
        }
      } on ApiException catch (error) {
        if (!mounted) return;
        setState(() {
          _loadingProgress = false;
          _progressError = error.message;
        });
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _selectProgressExercise(String? exerciseName) async {
    if (exerciseName == null || exerciseName == _selectedProgressExercise) {
      return;
    }
    setState(() {
      _selectedProgressExercise = exerciseName;
      _progressPoints.clear();
      _progressHasMore = false;
      _nextProgressPage = 1;
      _progressMoreError = null;
      _progressError = null;
      _loadingProgress = true;
    });
    await _loadProgressPage(reset: true);
  }

  Future<void> _loadProgressPage({required bool reset}) async {
    final exerciseName = _selectedProgressExercise;
    if (exerciseName == null) return;
    try {
      final page = await ApiService.instance.loadExerciseProgress(
        exerciseName,
        page: reset ? 1 : _nextProgressPage,
      );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _progressPoints
            ..clear()
            ..addAll(page.items.reversed);
          _nextProgressPage = 2;
        } else {
          _progressPoints.insertAll(0, page.items.reversed);
          _nextProgressPage = page.page + 1;
        }
        _progressHasMore = page.hasMore;
        _progressError = null;
        _progressMoreError = null;
        _loadingProgress = false;
        _loadingMoreProgress = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _progressError = error.message;
        _loadingProgress = false;
        _loadingMoreProgress = false;
      });
    }
  }

  Future<void> _loadMoreProgress() async {
    if (!_progressHasMore || _loadingMoreProgress || _loadingProgress) return;
    final exerciseName = _selectedProgressExercise;
    if (exerciseName == null) return;
    setState(() {
      _loadingMoreProgress = true;
      _progressMoreError = null;
    });
    try {
      final page = await ApiService.instance.loadExerciseProgress(
        exerciseName,
        page: _nextProgressPage,
      );
      if (!mounted) return;
      setState(() {
        _progressPoints.insertAll(0, page.items.reversed);
        _progressHasMore = page.hasMore;
        _nextProgressPage = page.page + 1;
        _loadingMoreProgress = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMoreProgress = false;
        _progressMoreError = error.message;
      });
    }
  }

  Future<void> _retryProgress() async {
    if (_selectedProgressExercise == null) {
      await _loadFirstPage();
      return;
    }
    setState(() {
      _progressError = null;
      _loadingProgress = true;
    });
    await _loadProgressPage(reset: true);
  }

  Future<void> _loadNextPage() async {
    if (!_hasMore || _loading || _loadingMore || _loadingMoreError != null) {
      return;
    }
    setState(() => _loadingMore = true);
    try {
      final page = await ApiService.instance.loadDashboardActivities(
        page: _nextPage,
      );
      if (!mounted) return;
      setState(() {
        _activities.addAll(page.items);
        _hasMore = page.hasMore;
        _nextPage = page.page + 1;
        _loadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _loadingMoreError = error.message;
      });
    }
  }

  Future<void> _retryNextPage() async {
    setState(() => _loadingMoreError = null);
    await _loadNextPage();
  }

  Future<void> _logout() async {
    String? errorMessage;
    try {
      await ApiService.instance.logout();
    } on ApiException catch (error) {
      errorMessage = error.message;
    }
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => LoginScreen(errorMessage: errorMessage),
      ),
    );
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    if (hours > 0) return '${hours}h ${remainingMinutes}m';
    return '${remainingMinutes}m';
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month · $hour:$minute';
  }

  Widget _summaryCards(BuildContext context) {
    final summary = _summary!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Resumo da semana',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.timer, size: 40, color: Colors.blue),
                        const SizedBox(height: 8),
                        const Text(
                          'Tempo Total',
                          style: TextStyle(color: Colors.grey),
                        ),
                        Text(
                          _formatDuration(summary.tempoTotalMinutos),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.fitness_center,
                          size: 40,
                          color: Colors.orange,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Séries Totais',
                          style: TextStyle(color: Colors.grey),
                        ),
                        Text(
                          '${summary.seriesTotais}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _chartDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _progressSection() {
    final points = _progressPoints;
    final firstLabel = points.isEmpty ? '' : _chartDate(points.first.data);
    final lastLabel = points.isEmpty ? '' : _chartDate(points.last.data);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Evolução por exercício',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (_progressExercises.isEmpty)
              const Text(
                'Registre exercícios com carga e repetições para acompanhar a evolução.',
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _selectedProgressExercise,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Exercício',
                  border: OutlineInputBorder(),
                ),
                items: _progressExercises
                    .map(
                      (name) =>
                          DropdownMenuItem(value: name, child: Text(name)),
                    )
                    .toList(),
                onChanged: _loadingProgress ? null : _selectProgressExercise,
              ),
            if (_progressError != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _progressError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _retryProgress,
                    child: const Text('Tentar carregar a evolução novamente'),
                  ),
                ],
              )
            else if (_loadingProgress)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_progressExercises.isNotEmpty) ...[
              const SizedBox(height: 16),
              ProgressChart(
                title: 'Carga',
                unit: ' kg',
                color: Colors.blue,
                values: points
                    .map((point) => point.cargaKg.toDouble())
                    .toList(),
                firstLabel: firstLabel,
                lastLabel: lastLabel,
              ),
              const SizedBox(height: 12),
              ProgressChart(
                title: 'Repetições',
                unit: '',
                color: Colors.deepOrange,
                values: points
                    .map((point) => point.repeticoes.toDouble())
                    .toList(),
                firstLabel: firstLabel,
                lastLabel: lastLabel,
              ),
              if (_progressMoreError != null)
                Text(
                  _progressMoreError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_progressHasMore || _progressMoreError != null)
                Align(
                  alignment: Alignment.center,
                  child: TextButton(
                    onPressed: _loadingMoreProgress
                        ? null
                        : _progressMoreError == null
                        ? _loadMoreProgress
                        : () {
                            setState(() => _progressMoreError = null);
                            _loadMoreProgress();
                          },
                    child: _loadingMoreProgress
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Carregar histórico anterior'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _activityCard(Treino workout) {
    final isCardio = workout.tipo.toLowerCase() == 'cardio';
    final name = workout.nomeSessao.toLowerCase();
    final icon = isCardio
        ? name.contains('bicicleta')
              ? Icons.directions_bike
              : Icons.directions_run
        : Icons.fitness_center;
    final color = isCardio
        ? name.contains('bicicleta')
              ? Colors.green
              : Colors.orange
        : Colors.blue;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(workout.nomeSessao),
        subtitle: Text(_formatDate(workout.data)),
        trailing: Text('${workout.tempoTotalMinutos}m'),
      ),
    );
  }

  Widget _buildListItem(BuildContext context, int index, int activityCount) {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadFirstPage,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (index == 0) return _summaryCards(context);
    if (index == 1) return _progressSection();
    if (index == 2) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(
          'Últimas Atividades',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      );
    }
    if (activityCount == 0) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Nenhuma atividade encontrada.')),
      );
    }
    if (index < 3 + activityCount) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: _activityCard(_activities[index - 3]),
      );
    }
    if (_loadingMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(_loadingMoreError!, textAlign: TextAlign.center),
            TextButton(
              onPressed: _retryNextPage,
              child: const Text('Carregar novamente'),
            ),
          ],
        ),
      );
    }
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Progresso'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Sair',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: refresh,
              child: ListView.builder(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _error != null
                    ? 1
                    : 3 +
                          (_activities.isEmpty ? 1 : _activities.length) +
                          ((_hasMore || _loadingMoreError != null) ? 1 : 0),
                itemBuilder: (context, index) =>
                    _buildListItem(context, index, _activities.length),
              ),
            ),
    );
  }
}
