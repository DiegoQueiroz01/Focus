import 'package:flutter/material.dart';
import 'package:focus/models/treino_model.dart';
import 'package:focus/service/api_service.dart';
import 'package:focus/views/treino_form_screen.dart';
import 'package:focus/views/treinos_detalhes_screen.dart';

class TreinoScreen extends StatefulWidget {
  const TreinoScreen({super.key});

  @override
  State<TreinoScreen> createState() => _TreinoScreenState();
}

class _TreinoScreenState extends State<TreinoScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<Treino> _workouts = [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  String? _loadingMoreError;
  int _nextPage = 1;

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
      final page = await ApiService.instance.loadWorkouts();
      if (!mounted) return;
      setState(() {
        _workouts
          ..clear()
          ..addAll(page.items);
        _hasMore = page.hasMore;
        _nextPage = page.page + 1;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (!_hasMore || _loading || _loadingMore || _loadingMoreError != null) {
      return;
    }
    setState(() => _loadingMore = true);
    try {
      final page = await ApiService.instance.loadWorkouts(page: _nextPage);
      if (!mounted) return;
      setState(() {
        _workouts.addAll(page.items);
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

  Future<void> _openForm() async {
    final workout = await Navigator.push<Treino>(
      context,
      MaterialPageRoute(builder: (context) => const TreinoFormScreen()),
    );
    if (workout != null && mounted) {
      setState(() => _workouts.insert(0, workout));
    }
  }

  Future<void> _openDetails(Treino workout) {
    return Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => TreinoDetalhesScreen(treino: workout),
      ),
    );
  }

  Widget _buildListItem(BuildContext context, int index) {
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
    if (_workouts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: Text('Nenhum treino encontrado.')),
      );
    }
    if (index < _workouts.length) {
      final workout = _workouts[index];
      return Card(
        margin: const EdgeInsets.all(8),
        child: ListTile(
          leading: const Icon(Icons.fitness_center, color: Colors.blue),
          title: Text(
            workout.nomeSessao,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text('${workout.exercicios.length} exercícios cadastrados'),
          onTap: () => _openDetails(workout),
        ),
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
      appBar: AppBar(title: const Text('Meus Treinos')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadFirstPage,
              child: ListView.builder(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _error != null
                    ? 1
                    : (_workouts.isEmpty
                          ? 1
                          : _workouts.length +
                              ((_hasMore || _loadingMoreError != null) ? 1 : 0)),
                itemBuilder: _buildListItem,
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openForm,
        child: const Icon(Icons.add),
      ),
    );
  }
}
