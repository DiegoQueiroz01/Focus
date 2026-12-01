import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:focus/models/treino_model.dart';
import 'package:focus/service/api_service.dart';

class TreinoFormScreen extends StatefulWidget {
  const TreinoFormScreen({super.key});

  @override
  State<TreinoFormScreen> createState() => _TreinoFormScreenState();
}

class _TreinoFormScreenState extends State<TreinoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _durationController = TextEditingController(text: '0');
  final List<Exercicio> _exercises = [];
  String _kind = 'Musculação';
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _openExerciseDialog() async {
    final nameController = TextEditingController();
    final setsController = TextEditingController();
    final loadController = TextEditingController();
    final repetitionsController = TextEditingController();
    final exercise = await showDialog<Exercicio>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Novo Exercício'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nome do exercício'),
              ),
              TextField(
                controller: setsController,
                decoration: const InputDecoration(labelText: 'Número de séries'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              TextField(
                controller: loadController,
                decoration: const InputDecoration(labelText: 'Carga (kg)'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              TextField(
                controller: repetitionsController,
                decoration: const InputDecoration(labelText: 'Repetições'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty ||
                  (int.tryParse(setsController.text) ?? 0) <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Informe o nome do exercício e ao menos uma série.'),
                  ),
                );
                return;
              }
              Navigator.pop(
                context,
                Exercicio(
                  nome: nameController.text.trim(),
                  series: int.tryParse(setsController.text) ?? 0,
                  cargaKg: int.tryParse(loadController.text) ?? 0,
                  repeticoes: int.tryParse(repetitionsController.text) ?? 0,
                ),
              );
            },
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
    nameController.dispose();
    setsController.dispose();
    loadController.dispose();
    repetitionsController.dispose();
    if (exercise != null && mounted) {
      setState(() => _exercises.add(exercise));
    }
  }

  Future<void> _saveWorkout() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final workout = Treino(
      nomeSessao: _nameController.text.trim(),
      tipo: _kind,
      tempoTotalMinutos: int.tryParse(_durationController.text) ?? 0,
      exercicios: List.of(_exercises),
    );
    try {
      final savedWorkout = await ApiService.instance.createWorkout(workout);
      if (!mounted) return;
      Navigator.pop(context, savedWorkout);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inserir Treino')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Informe o nome da sessão.'
                  : null,
              decoration: const InputDecoration(
                labelText: 'Nome da sessão',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _kind,
              decoration: const InputDecoration(
                labelText: 'Tipo de treino',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Musculação',
                  child: Text('Musculação'),
                ),
                DropdownMenuItem(value: 'Cardio', child: Text('Cardio')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _kind = value);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                final duration = int.tryParse(value ?? '');
                if (duration == null || duration > 1440) {
                  return 'Informe uma duração entre 0 e 1440 minutos.';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'Duração',
                suffixText: 'min',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: _openExerciseDialog,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar exercício'),
            ),
            const Divider(height: 28),
            if (_exercises.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('Nenhum exercício adicionado.')),
              )
            else
              for (final (index, exercise) in _exercises.indexed)
                Card(
                  child: ListTile(
                    title: Text(exercise.nome),
                    subtitle: Text(
                      '${exercise.series} séries • ${exercise.repeticoes} reps • ${exercise.cargaKg} kg',
                    ),
                    trailing: IconButton(
                      tooltip: 'Remover exercício',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _exercises.removeAt(index)),
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _saveWorkout,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar sessão de treino'),
            ),
          ],
        ),
      ),
    );
  }
}
