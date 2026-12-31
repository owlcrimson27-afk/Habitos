import 'package:flutter/material.dart';

import '../app.dart';
import '../models/habit.dart';
import '../services/habit_repository.dart';
import '../services/notification_service.dart';
import '../widgets/lumi_bubble.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repository = HabitRepository();
  int _tab = 0;
  bool _loading = true;
  String? _error;
  List<Habit> _habits = [];
  List<Map<String, dynamic>> _trees = [];
  List<Map<String, dynamic>> _completions = [];
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _pet = {};
  int _tutorialStep = 0;
  bool _working = false;

  static const _days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  static const _tutorial = [
    '¡Hola! Soy LUMI. Cada hábito que cultivas se convierte en experiencia para tu mundo. Avanza a tu ritmo: descansar también está bien.',
    'En Hábitos puedes crear actividades, elegir categorías y registrar avances. Completar un hábito suma experiencia sin penalizar los días de pausa.',
    'Mi mundo reúne tu mascota y cinco árboles: Vitalidad, Sabiduría, Serenidad, Disciplina y Fe.',
    'Estadísticas muestra el historial reciente para ayudarte a observar tendencias, no para juzgarte.',
    'En Perfil encontrarás tus ajustes y podrás volver a este recorrido cuando quieras.',
  ];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait<Object>([
        _repository.profile(),
        _repository.habits(),
        _repository.trees(),
        _repository.pet(),
        _repository.completions(DateTime.now().subtract(const Duration(days: 30))),
        _repository.tutorialStep(),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = values[0] as Map<String, dynamic>;
        _habits = values[1] as List<Habit>;
        _trees = values[2] as List<Map<String, dynamic>>;
        _pet = values[3] as Map<String, dynamic>;
        _completions = values[4] as List<Map<String, dynamic>>;
        _tutorialStep = values[5] as int;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _perform(Future<void> Function() action, {String? success}) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await action();
      await _refresh();
      if (mounted && success != null) _message(success);
    } catch (error) {
      if (mounted) _message(error.toString());
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('AUREN', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 2)),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView()
              : SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: IndexedStack(
                        index: _tab,
                        children: [
                          _homePage(),
                          _habitsPage(),
                          _worldPage(),
                          _statisticsPage(),
                          _profilePage(),
                        ],
                      ),
                    ),
                  ),
                ),
      floatingActionButton: !_loading && _error == null && _tab == 1
          ? FloatingActionButton.extended(
              onPressed: _working ? null : () => _editHabit(),
              icon: const Icon(Icons.add),
              label: const Text('Nuevo hábito'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.checklist_rounded), label: 'Hábitos'),
          NavigationDestination(icon: Icon(Icons.forest_outlined), selectedIcon: Icon(Icons.forest), label: 'Mi mundo'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Estadísticas'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 42, color: AurenApp.forest),
              const SizedBox(height: 16),
              const Text('No pudimos cargar tu espacio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
            ],
          ),
        ),
      );

  Widget _page(List<Widget> children) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: children,
      );

  Widget _homePage() {
    final active = _habits.where((habit) => !habit.isPaused).toList();
    final done = active.where((habit) => habit.doneToday).length;
    final xp = (_profile['total_xp'] as num?)?.toInt() ?? 0;
    final level = xp ~/ 100 + 1;
    final progress = (xp % 100) / 100;
    return _page([
      Text('Tu crecimiento comienza hoy', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: AurenApp.forest)),
      const SizedBox(height: 5),
      const Text('Pequeños pasos. Cambios reales.'),
      const SizedBox(height: 18),
      Card(
        color: AurenApp.forest,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [Icon(Icons.park_rounded, color: AurenApp.leaf), SizedBox(width: 10), Text('Tu mundo está creciendo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17))]),
              const SizedBox(height: 18),
              Center(child: Icon(_treeIcon(_trees.fold<int>(0, (sum, tree) => sum + ((tree['stage'] as num?)?.toInt() ?? 0))), size: 70, color: AurenApp.leaf)),
              const SizedBox(height: 10),
              Text('Nivel $level  ·  $xp XP', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(12), child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: Colors.white24, color: AurenApp.gold)),
              const SizedBox(height: 6),
              Text('${100 - xp % 100} XP para el siguiente nivel', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      if (_tutorialStep < _tutorial.length) ...[
        LumiBubble(
          message: _tutorial[_tutorialStep],
          onTap: _working
              ? null
              : () => _perform(
                    () => _repository.updateTutorial((_tutorialStep + 1).clamp(0, _tutorial.length).toInt()),
                    success: _tutorialStep == _tutorial.length - 1 ? 'Recorrido completado. Puedes repetirlo desde Perfil.' : 'Siguiente consejo de LUMI.',
                  ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _working ? null : () => _perform(() => _repository.updateTutorial(_tutorial.length)),
            child: const Text('Ahora no'),
          ),
        ),
      ] else
        const LumiBubble(message: 'Cada paso cuenta. Explora tu mundo cuando quieras; aquí no hay prisa.'),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Hábitos de hoy', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          Text('$done/${active.length}', style: const TextStyle(color: AurenApp.forest, fontWeight: FontWeight.bold)),
        ],
      ),
      const SizedBox(height: 8),
      if (active.isEmpty)
        _emptyCard('Todavía no hay hábitos', 'Crea un hábito pequeño para empezar a cultivar tu mundo.')
      else
        ...active.take(4).map(_habitCard),
      if (active.length > 4)
        TextButton(onPressed: () => setState(() => _tab = 1), child: const Text('Ver todos los hábitos')),
    ]);
  }

  Widget _habitsPage() {
    if (_habits.isEmpty) {
      return _page([
        Text('Cultiva a tu ritmo', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Elige una acción concreta y amable contigo. Puedes pausar o cambiar tus hábitos cuando quieras.'),
        const SizedBox(height: 16),
        _emptyCard('Tu jardín empieza con una semilla', 'Pulsa “Nuevo hábito” para crear el primero.'),
      ]);
    }
    final grouped = <HabitCategory, List<Habit>>{};
    for (final habit in _habits) {
      grouped.putIfAbsent(habit.category, () => []).add(habit);
    }
    return _page([
      Text('Tus hábitos', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Sin rachas rotas ni penalizaciones: retoma cuando te venga bien.'),
      const SizedBox(height: 16),
      for (final entry in grouped.entries) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 7, top: 8),
          child: Text(entry.key.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AurenApp.forest)),
        ),
        ...entry.value.map(_habitCard),
      ],
    ]);
  }

  Widget _habitCard(Habit habit) => Card(
        margin: const EdgeInsets.only(bottom: 9),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Icon(
            habit.doneToday ? Icons.check_circle : habit.type == HabitType.reduce ? Icons.remove_circle_outline : Icons.eco_outlined,
            color: habit.doneToday ? const Color(0xFF32634A) : const Color(0xFF54865A),
          ),
          title: Text(habit.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text([
            habit.type == HabitType.reduce ? 'Reducir' : habit.category.label,
            habit.frequency == 'weekly' ? 'Semanal' : 'Diario',
            '+${habit.type == HabitType.reduce ? 10 : 15} XP',
            if (habit.isPaused) 'En pausa',
          ].join(' · ')),
          trailing: _tab == 1
              ? PopupMenuButton<String>(
                  onSelected: (action) => _habitAction(action, habit),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: habit.isPaused ? 'resume' : 'pause', child: Text(habit.isPaused ? 'Reanudar' : 'Pausar')),
                    const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                )
              : IconButton(
                  tooltip: habit.doneToday ? 'Completado hoy' : 'Registrar avance',
                  onPressed: _working ||
                          habit.doneToday ||
                          habit.isPaused ||
                          (habit.frequency == 'weekly' && !habit.daysOfWeek.contains(DateTime.now().weekday))
                      ? null
                      : () => _perform(
                            () async {
                              final xp = await _repository.complete(habit.id, amount: habit.targetValue);
                              _message(xp > 0 ? 'Hábito completado · +$xp XP' : 'Este hábito ya se registró hoy.');
                            },
                          ),
                  icon: Icon(habit.doneToday ? Icons.check_circle : Icons.add_circle_outline),
                ),
        ),
      );

  Widget _worldPage() {
    final petName = _pet['name'] as String? ?? 'Tu compañera';
    final stage = (_pet['evolution_stage'] as num?)?.toInt() ?? 0;
    final petXp = (_pet['experience'] as num?)?.toInt() ?? 0;
    return _page([
      Text('Mi mundo', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Un espacio que refleja tus avances, sin perder crecimiento cuando haces una pausa.'),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(Icons.cruelty_free_rounded, size: 70, color: Color.lerp(const Color(0xFF8CCB92), AurenApp.gold, stage / 4)),
              const SizedBox(height: 8),
              Text(petName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              Text('Etapa ${stage + 1} · $petXp de experiencia', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  _petButton('Jugar', 'play', Icons.sports_esports_outlined),
                  _petButton('Alimentar', 'feed', Icons.restaurant_outlined),
                  _petButton('Descansar', 'rest', Icons.bedtime_outlined),
                  OutlinedButton.icon(onPressed: _working ? null : _renamePet, icon: const Icon(Icons.edit_outlined), label: const Text('Nombre')),
                ],
              ),
              const SizedBox(height: 6),
              const Text('El cuidado es opcional; tu mascota siempre está bien.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text('Árboles de crecimiento', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ..._trees.map(_treeCard),
    ]);
  }

  Widget _petButton(String label, String action, IconData icon) => OutlinedButton.icon(
        onPressed: _working ? null : () => _perform(() => _repository.interactWithPet(action), success: 'Un momento agradable para ${label.toLowerCase()}.'),
        icon: Icon(icon),
        label: Text(label),
      );

  Widget _treeCard(Map<String, dynamic> tree) {
    const names = {
      'vitality': 'Vitalidad',
      'wisdom': 'Sabiduría',
      'serenity': 'Serenidad',
      'discipline': 'Disciplina',
      'faith': 'Fe',
    };
    const icons = {
      'vitality': Icons.local_florist_outlined,
      'wisdom': Icons.menu_book_outlined,
      'serenity': Icons.spa_outlined,
      'discipline': Icons.park_outlined,
      'faith': Icons.wb_twilight_outlined,
    };
    final key = tree['tree_key'] as String? ?? '';
    final xp = (tree['growth_xp'] as num?)?.toInt() ?? 0;
    final stage = (tree['stage'] as num?)?.toInt() ?? 0;
    return Card(
      child: ListTile(
        leading: Icon(icons[key] ?? Icons.park_outlined, color: AurenApp.forest, size: 30),
        title: Text(names[key] ?? key, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('Etapa ${stage + 1} · $xp XP de crecimiento'),
        trailing: Icon(_treeIcon(stage), color: const Color(0xFF54865A)),
      ),
    );
  }

  IconData _treeIcon(int growth) => growth < 2 ? Icons.eco_outlined : Icons.park_rounded;

  Widget _statisticsPage() {
    final now = DateTime.now();
    final week = List.generate(7, (index) => DateTime(now.year, now.month, now.day - 6 + index));
    final dailyCounts = <String, int>{};
    final categories = <String, int>{};
    for (final row in _completions) {
      if (row['rewarded'] != true) continue;
      final date = row['completed_on'] as String;
      dailyCounts[date] = (dailyCounts[date] ?? 0) + 1;
      final habit = row['habits'] as Map<String, dynamic>?;
      final category = habit?['category'] as String? ?? 'personal';
      categories[category] = (categories[category] ?? 0) + 1;
    }
    final maxCount = week.map((day) => dailyCounts[_date(day)] ?? 0).fold<int>(1, (max, count) => count > max ? count : max);
    return _page([
      Text('Tu progreso', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Observa lo que has cultivado en los últimos 30 días. Cada regreso suma.'),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Hábitos completados · últimos 7 días', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var index = 0; index < week.length; index++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text('${dailyCounts[_date(week[index])] ?? 0}', style: const TextStyle(fontSize: 11)),
                            const SizedBox(height: 5),
                            Container(
                              height: 74.0 * ((dailyCounts[_date(week[index])] ?? 0) / maxCount).clamp(0.05, 1).toDouble(),
                              width: 18,
                              decoration: BoxDecoration(color: AurenApp.forest, borderRadius: BorderRadius.circular(8)),
                            ),
                            const SizedBox(height: 6),
                            Text(_days[week[index].weekday - 1], style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.auto_awesome, color: AurenApp.gold),
          title: const Text('Progreso acumulado'),
          subtitle: Text('${_completions.where((row) => row['rewarded'] == true).length} hábitos en 30 días · ${_profile['total_xp'] ?? 0} XP en total'),
        ),
      ),
      const SizedBox(height: 10),
      Text('Por categoría · últimos 30 días', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      for (final entry in categories.entries)
        Card(
          child: ListTile(
            leading: const Icon(Icons.spa_outlined, color: AurenApp.forest),
            title: Text(HabitCategory.fromValue(entry.key).label),
            trailing: Text('${entry.value}', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
    ]);
  }

  Widget _profilePage() {
    final displayName = _profile['display_name'] as String? ?? '';
    return _page([
      Text('Tu perfil', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text(displayName.isEmpty ? 'Añade tu nombre' : displayName),
          subtitle: const Text('Guardado solo en este dispositivo'),
          trailing: IconButton(onPressed: _working ? null : _editDisplayName, icon: const Icon(Icons.edit_outlined)),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.auto_awesome, color: AurenApp.forest),
          title: const Text('Volver a ver el tutorial de LUMI'),
          subtitle: const Text('Puedes repetirlo cuando quieras.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _working
              ? null
              : () => _perform(() => _repository.updateTutorial(0), success: 'Tutorial reiniciado. Vuelve a Inicio para retomarlo.'),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.notifications_outlined, color: AurenApp.forest),
          title: const Text('Probar notificación local'),
          subtitle: const Text('El permiso se solicitará solo al probarla.'),
          onTap: _working ? null : _testNotification,
        ),
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: _working ? null : _clearLocalData,
        child: const Text('Borrar mis datos de este dispositivo', style: TextStyle(color: Colors.red)),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('AUREN • Cada hábito es una semilla.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 12)),
      ),
    ]);
  }

  String _date(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Widget _emptyCard(String title, String message) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(Icons.spa_outlined, size: 38, color: AurenApp.forest),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  Future<void> _habitAction(String action, Habit habit) async {
    if (action == 'edit') return _editHabit(habit);
    if (action == 'pause' || action == 'resume') {
      await _perform(
        () => _repository.setPaused(habit, action == 'pause'),
        success: action == 'pause' ? 'Hábito pausado, sin perder tu progreso.' : 'Hábito reanudado.',
      );
      return;
    }
    if (action == 'delete' && mounted) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Eliminar este hábito?'),
          content: const Text('Su historial y progreso asociado también se eliminarán. Esta acción no se puede deshacer.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
          ],
        ),
      );
      if (confirmed == true) await _perform(() => _repository.deleteHabit(habit.id), success: 'Hábito eliminado.');
    }
  }

  Future<void> _editHabit([Habit? existing]) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final description = TextEditingController(text: existing?.description ?? '');
    final target = TextEditingController(text: (existing?.targetValue ?? 1).toString());
    final unit = TextEditingController(text: existing?.targetUnit ?? 'veces');
    var category = existing?.category ?? HabitCategory.personal;
    var type = existing?.type ?? HabitType.build;
    var frequency = existing?.frequency ?? 'daily';
    var days = existing?.daysOfWeek.toSet() ?? {1, 2, 3, 4, 5, 6, 7};
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Nuevo hábito' : 'Editar hábito'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      maxLength: 80,
                      decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Por ejemplo: caminar 15 minutos'),
                      validator: (value) => value == null || value.trim().isEmpty ? 'Escribe un nombre.' : null,
                    ),
                    TextFormField(controller: description, maxLength: 500, decoration: const InputDecoration(labelText: 'Descripción (opcional)')),
                    DropdownButtonFormField<HabitCategory>(
                      value: category,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: HabitCategory.values.map((item) => DropdownMenuItem(value: item, child: Text(item.label))).toList(),
                      onChanged: (value) => setDialogState(() => category = value ?? category),
                    ),
                    DropdownButtonFormField<HabitType>(
                      value: type,
                      decoration: const InputDecoration(labelText: 'Tipo de hábito'),
                      items: const [
                        DropdownMenuItem(value: HabitType.build, child: Text('Cultivar un hábito')),
                        DropdownMenuItem(value: HabitType.reduce, child: Text('Reducir una conducta')),
                      ],
                      onChanged: (value) => setDialogState(() => type = value ?? type),
                    ),
                    DropdownButtonFormField<String>(
                      value: frequency,
                      decoration: const InputDecoration(labelText: 'Frecuencia'),
                      items: const [
                        DropdownMenuItem(value: 'daily', child: Text('Diaria')),
                        DropdownMenuItem(value: 'weekly', child: Text('Semanal')),
                      ],
                      onChanged: (value) => setDialogState(() {
                        frequency = value ?? frequency;
                        if (frequency == 'daily') days = {1, 2, 3, 4, 5, 6, 7};
                      }),
                    ),
                    if (frequency == 'weekly') ...[
                      const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(top: 14), child: Text('Días de la semana'))),
                      Wrap(
                        spacing: 4,
                        children: List.generate(7, (index) {
                          final day = index + 1;
                          return FilterChip(
                            label: Text(_days[index]),
                            selected: days.contains(day),
                            onSelected: (selected) => setDialogState(() {
                              if (selected) {
                                days.add(day);
                              } else if (days.length > 1) {
                                days.remove(day);
                              }
                            }),
                          );
                        }),
                      ),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: target,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Objetivo por registro'),
                            validator: (value) => double.tryParse(value ?? '') == null || double.parse(value!) <= 0 ? 'Usa un valor mayor que 0.' : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: unit,
                            maxLength: 24,
                            decoration: const InputDecoration(labelText: 'Unidad'),
                            validator: (value) => value == null || value.trim().isEmpty ? 'Indica una unidad.' : null,
                          ),
                        ),
                      ],
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Objetivo semanal y recordatorios horarios: disponibles en una siguiente etapa.', style: TextStyle(fontSize: 12, color: Colors.black54)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context, true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      await _perform(
        () => _repository.saveHabit(
          id: existing?.id,
          title: title.text,
          description: description.text,
          category: category,
          type: type,
          frequency: frequency,
          targetValue: double.parse(target.text),
          targetUnit: unit.text,
          daysOfWeek: frequency == 'daily' ? [1, 2, 3, 4, 5, 6, 7] : days.toList()..sort(),
        ),
        success: existing == null ? 'Hábito creado.' : 'Hábito actualizado.',
      );
    }
    title.dispose();
    description.dispose();
    target.dispose();
    unit.dispose();
  }

  Future<void> _renamePet() async {
    final controller = TextEditingController(text: _pet['name'] as String? ?? '');
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nombre de tu compañera'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLength: 24,
            validator: (value) => value == null || value.trim().isEmpty ? 'El nombre no puede estar vacío.' : null,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) await _perform(() => _repository.renamePet(name), success: 'Nombre actualizado.');
  }

  Future<void> _editDisplayName() async {
    final controller = TextEditingController(text: _profile['display_name'] as String? ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nombre para mostrar'),
        content: TextField(controller: controller, maxLength: 60, decoration: const InputDecoration(labelText: 'Nombre')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Guardar')),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.isNotEmpty) await _perform(() => _repository.updateDisplayName(name), success: 'Perfil actualizado.');
  }

  Future<void> _testNotification() async {
    await _perform(() async {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) throw Exception('El permiso de notificaciones no está disponible. Puedes activarlo en los ajustes del dispositivo.');
      await NotificationService.instance.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
        title: 'LUMI te acompaña ✨',
        body: 'Un pequeño paso también es progreso.',
      );
    }, success: 'Notificación local enviada.');
  }

  Future<void> _clearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar los datos locales'),
        content: const Text('Se borrarán tus hábitos y el progreso guardado en este dispositivo. Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmed == true) await _perform(_repository.clearData, success: 'Datos locales eliminados.');
  }
}
