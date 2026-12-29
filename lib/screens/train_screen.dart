import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/seed_data.dart';
import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import 'active_workout_screen.dart';

class TrainScreen extends StatefulWidget {
  final FitnessStore store;

  const TrainScreen({super.key, required this.store});

  @override
  State<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends State<TrainScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _search = '';
  String _selectedMuscle = 'All';
  String _selectedEquip = 'All';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Train',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5),
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  if (widget.store.activeWorkout == null) {
                    widget.store.startEmptyWorkout();
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            ActiveWorkoutScreen(store: widget.store)),
                  );
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text(widget.store.activeWorkout != null
                    ? 'Resume'
                    : 'Empty Workout'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TabBar(
          controller: _tabCtrl,
          indicatorColor: accent,
          labelColor: accent,
          dividerColor: AppColors.borderFor(context),
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          tabs: const [
            Tab(text: 'Plans'),
            Tab(text: 'Exercises'),
            Tab(text: 'History'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildPlansTab(context),
              _buildExercisesTab(context),
              _buildHistoryTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlansTab(BuildContext context) {
    final routines = widget.store.allRoutines;
    final accent = AppColors.accentFor(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${routines.length} Workout Plans',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedText(context),
              ),
            ),
            TextButton.icon(
              onPressed: () => _showCreateRoutineSheet(context),
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('New Custom Plan'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...routines.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardFor(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderFor(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: (r.isCustom
                                    ? AppColors.violet
                                    : AppColors.cyan)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            r.isCustom ? 'Custom' : r.category,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: r.isCustom
                                  ? AppColors.violet
                                  : AppColors.cyan,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${r.difficulty} · ~${r.durationMin} min',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.mutedText(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        if (r.isCustom)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 19),
                            onPressed: () =>
                                widget.store.deleteCustomRoutine(r.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      r.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (r.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        r.description,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.mutedText(context),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: r.exercises
                          .map((e) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: AppColors.borderFor(context)),
                                ),
                                child: Text(
                                  '${e.exerciseName} (${e.targetSets}×${e.targetReps})',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                        ),
                        onPressed: () {
                          widget.store.startRoutineWorkout(r);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ActiveWorkoutScreen(store: widget.store),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text('Start Plan'),
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildExercisesTab(BuildContext context) {
    final filtered = SeedData.exercises.where((e) {
      final mOk = _selectedMuscle == 'All' || e.muscleGroup == _selectedMuscle;
      final eqOk = _selectedEquip == 'All' || e.equipment == _selectedEquip;
      final qOk = _search.isEmpty ||
          e.name.toLowerCase().contains(_search.toLowerCase()) ||
          e.muscleGroup.toLowerCase().contains(_search.toLowerCase());
      return mOk && eqOk && qOk;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search 30+ exercises...',
            ),
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: SeedData.muscleGroups.map((m) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(m),
                  selected: _selectedMuscle == m,
                  onSelected: (_) => setState(() => _selectedMuscle = m),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: SeedData.equipmentTypes.map((eq) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(eq, style: const TextStyle(fontSize: 11.5)),
                  selected: _selectedEquip == eq,
                  onSelected: (_) => setState(() => _selectedEquip = eq),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final ex = filtered[i];
              final pr = widget.store.personalRecords[ex.id];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => _showExerciseDetail(context, ex, pr),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardFor(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderFor(context)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.cyan.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.fitness_center,
                              color: AppColors.cyan, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14.5),
                              ),
                              Text(
                                '${ex.muscleGroup} · ${ex.equipment} · ${ex.difficulty}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.mutedText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (pr != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.amber.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              pr.bestWeightKg > 0
                                  ? widget.store.formatWeight(pr.bestWeightKg,
                                      decimals: 0)
                                  : '${pr.bestReps}r',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.amber,
                              ),
                            ),
                          ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    final logs = widget.store.workouts;
    if (logs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No workouts logged yet.\nPick a plan and hit your first session!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedText(context)),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: logs.length,
      itemBuilder: (_, i) {
        final log = logs[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.cardFor(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderFor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${DateFormat('EEE, d MMM').format(log.startedAt)} · ${(log.durationSec / 60).round()} min · ${log.totalSets} sets',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.mutedText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (log.prCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '🏆 ${log.prCount} PR',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.amber,
                          ),
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 19),
                      onPressed: () => widget.store.deleteWorkout(log.id),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Volume: ${widget.store.formatWeight(log.totalVolumeKg, decimals: 0)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentFor(context),
                  ),
                ),
                const SizedBox(height: 8),
                ...log.exercises.map((ex) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${ex.sets.length}× ${ex.exerciseName}',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          Text(
                            ex.sets.isEmpty
                                ? ''
                                : ex.sets
                                    .map((s) => s.weightKg > 0
                                        ? '${widget.store.formatWeight(s.weightKg, decimals: 0)}×${s.reps}'
                                        : '${s.reps}r')
                                    .take(3)
                                    .join(', '),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText(context),
                            ),
                          ),
                        ],
                      ),
                    )),
                if (log.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '"${log.notes}"',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.mutedText(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExerciseDetail(
      BuildContext context, ExerciseDef ex, PersonalRecord? pr) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ex.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(label: Text(ex.muscleGroup)),
                  Chip(label: Text(ex.equipment)),
                  Chip(label: Text(ex.difficulty)),
                ],
              ),
              if (ex.secondaryMuscles.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Also works: ${ex.secondaryMuscles.join(', ')}',
                  style: TextStyle(
                      fontSize: 12.5, color: AppColors.mutedText(context)),
                ),
              ],
              if (pr != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events, color: AppColors.amber),
                      const SizedBox(width: 8),
                      Text(
                        pr.bestWeightKg > 0
                            ? 'PR: ${widget.store.formatWeight(pr.bestWeightKg)} × ${pr.bestReps} (e1RM ${widget.store.formatWeight(pr.estimated1RM)})'
                            : 'PR: ${pr.bestReps} reps',
                        style: const TextStyle(
                            color: AppColors.amber,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text('How to Perform',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...ex.instructions.asMap().entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key + 1}. ',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentFor(context),
                          ),
                        ),
                        Expanded(
                          child: Text(entry.value,
                              style: const TextStyle(height: 1.35)),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.tips_and_updates_outlined,
                        color: AppColors.cyan, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ex.tip,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (widget.store.activeWorkout == null) {
                      widget.store.startEmptyWorkout(ex.muscleGroup);
                    }
                    widget.store.addExerciseToActiveWorkout(ex);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ActiveWorkoutScreen(store: widget.store),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add to Active Workout'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateRoutineSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final selectedIds = <String>{'push_ups', 'goblet_squat'};

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (ctx, scrollCtrl) => StatefulBuilder(
          builder: (ctx, setState) => Column(
            children: [
              const SizedBox(height: 14),
              const Text('Create Custom Plan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Plan name (e.g. Upper Body A)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Short goal / description'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: SeedData.exercises.length,
                  itemBuilder: (_, i) {
                    final ex = SeedData.exercises[i];
                    final checked = selectedIds.contains(ex.id);
                    return CheckboxListTile(
                      value: checked,
                      title: Text(ex.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${ex.muscleGroup} · ${ex.equipment}'),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            selectedIds.add(ex.id);
                          } else {
                            selectedIds.remove(ex.id);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (selectedIds.isEmpty) return;
                        final templates = selectedIds
                            .map((id) => SeedData.exerciseById(id)!)
                            .map((ex) => RoutineExerciseTemplate(
                                  exerciseId: ex.id,
                                  exerciseName: ex.name,
                                  muscleGroup: ex.muscleGroup,
                                  targetSets: 3,
                                  targetReps: ex.isBodyweight ? 12 : 10,
                                ))
                            .toList();
                        widget.store.addCustomRoutine(WorkoutRoutine(
                          id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                          name: nameCtrl.text.trim().isEmpty
                              ? 'Custom Routine'
                              : nameCtrl.text.trim(),
                          category: 'Custom',
                          difficulty: 'Custom',
                          durationMin: (templates.length * 8).clamp(15, 90),
                          description: descCtrl.text.trim(),
                          exercises: templates,
                          isCustom: true,
                        ));
                        Navigator.pop(ctx);
                      },
                      child: Text(
                          'Save Plan (${selectedIds.length} exercises)'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
