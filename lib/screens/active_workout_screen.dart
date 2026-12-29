import 'package:flutter/material.dart';

import '../data/seed_data.dart';
import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import '../widgets/rest_timer_sheet.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  final FitnessStore store;

  const ActiveWorkoutScreen({super.key, required this.store});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final draft = widget.store.activeWorkout;
        if (draft == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Workout')),
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to Training'),
              ),
            ),
          );
        }

        final accent = AppColors.accentFor(context);
        final elapsed = formatTimerSeconds(widget.store.elapsedWorkoutSec);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.name,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Elapsed $elapsed',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Rest timer',
                onPressed: () => RestTimerSheet.show(context, widget.store),
                icon: Badge(
                  isLabelVisible: widget.store.hasActiveRest,
                  label: Text(formatTimerSeconds(widget.store.restRemainingSec)),
                  child: const Icon(Icons.timer_outlined),
                ),
              ),
              TextButton(
                onPressed: () => _confirmFinish(context),
                child: Text(
                  'Finish',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              if (widget.store.hasActiveRest)
                InkWell(
                  onTap: () => RestTimerSheet.show(context, widget.store),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.cyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.cyan.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timer, color: AppColors.cyan, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Rest: ${formatTimerSeconds(widget.store.restRemainingSec)}',
                          style: const TextStyle(
                            color: AppColors.cyan,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => widget.store.adjustRestTimer(15),
                          child: const Text('+15s'),
                        ),
                        TextButton(
                          onPressed: widget.store.stopRestTimer,
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                  ),
                ),

              if (draft.exercises.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.cardFor(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderFor(context)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.fitness_center, size: 42),
                      const SizedBox(height: 10),
                      const Text(
                        'Add your first exercise',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap below to browse 30+ exercises with form guides.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.mutedText(context)),
                      ),
                    ],
                  ),
                ),

              ...draft.exercises.asMap().entries.map((entry) {
                final exIdx = entry.key;
                final ex = entry.value;
                final pr = widget.store.personalRecords[ex.exerciseId];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _ExerciseLogCard(
                    store: widget.store,
                    exerciseIndex: exIdx,
                    exercise: ex,
                    currentPr: pr,
                  ),
                );
              }),

              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => _showExercisePicker(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Exercise'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Session notes (pump, energy, adjustments...)',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => _confirmDiscard(context),
                      child: const Text(
                        'Discard',
                        style: TextStyle(color: AppColors.coral),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () => _confirmFinish(context),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Finish Workout'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showExercisePicker(BuildContext context) async {
    String query = '';
    String selectedMuscle = 'All';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.92,
        builder: (ctx, scrollCtrl) => StatefulBuilder(
          builder: (ctx, setState) {
            final filtered = SeedData.exercises.where((e) {
              final matchMuscle =
                  selectedMuscle == 'All' || e.muscleGroup == selectedMuscle;
              final matchQuery = query.isEmpty ||
                  e.name.toLowerCase().contains(query.toLowerCase()) ||
                  e.equipment.toLowerCase().contains(query.toLowerCase());
              return matchMuscle && matchQuery;
            }).toList();

            return Column(
              children: [
                const SizedBox(height: 12),
                const Text('Add Exercise',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search exercise or equipment...',
                    ),
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: SeedData.muscleGroups.map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m),
                          selected: selectedMuscle == m,
                          onSelected: (_) =>
                              setState(() => selectedMuscle = m),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final ex = filtered[i];
                      return ListTile(
                        title: Text(ex.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${ex.muscleGroup} · ${ex.equipment}'),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () {
                          widget.store.addExerciseToActiveWorkout(ex);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmFinish(BuildContext context) async {
    final log = await widget.store
        .finishActiveWorkout(notes: _notesCtrl.text.trim());
    if (!context.mounted) return;
    if (log == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No completed sets — workout discarded.')),
      );
      Navigator.of(context).pop();
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Workout Saved!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(log.name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text('Duration: ${(log.durationSec / 60).round()} min'),
            Text('Completed sets: ${log.totalSets}'),
            Text('Total volume: ${widget.store.formatWeight(log.totalVolumeKg, decimals: 0)}'),
            if (log.prCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                '🏆 ${log.prCount} new Personal Record${log.prCount > 1 ? 's' : ''}!',
                style: const TextStyle(
                  color: AppColors.amber,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Awesome'),
          ),
        ],
      ),
    );
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmDiscard(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard workout?'),
        content: const Text('Your logged sets in this session will be lost.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep going')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.store.discardActiveWorkout();
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

class _ExerciseLogCard extends StatelessWidget {
  final FitnessStore store;
  final int exerciseIndex;
  final LoggedExercise exercise;
  final PersonalRecord? currentPr;

  const _ExerciseLogCard({
    required this.store,
    required this.exerciseIndex,
    required this.exercise,
    required this.currentPr,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(context);
    return Container(
      padding: const EdgeInsets.all(14),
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
                      exercise.exerciseName,
                      style: const TextStyle(
                          fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      currentPr != null
                          ? 'Best: ${currentPr!.bestWeightKg > 0 ? '${store.formatWeight(currentPr!.bestWeightKg)} × ${currentPr!.bestReps}' : '${currentPr!.bestReps} reps'}'
                          : exercise.muscleGroup,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.mutedText(context),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () =>
                    store.removeExerciseFromActiveWorkout(exerciseIndex),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 34, child: Text('SET', style: _hdrStyle)),
              Expanded(
                  child: Text(store.weightUnit.toUpperCase(),
                      textAlign: TextAlign.center, style: _hdrStyle)),
              const Expanded(
                  child: Text('REPS',
                      textAlign: TextAlign.center, style: _hdrStyle)),
              const SizedBox(width: 56, child: Text('DONE', textAlign: TextAlign.center, style: _hdrStyle)),
            ],
          ),
          const SizedBox(height: 6),
          ...exercise.sets.asMap().entries.map((entry) {
            final setIdx = entry.key;
            final s = entry.value;
            return _SetRow(
              key: ValueKey('${exercise.exerciseId}_${exerciseIndex}_$setIdx'),
              store: store,
              exerciseIndex: exerciseIndex,
              setIndex: setIdx,
              set: s,
              accent: accent,
            );
          }),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => store.addSetToExercise(exerciseIndex),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Add Set'),
            ),
          ),
        ],
      ),
    );
  }
}

const _hdrStyle = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  color: Color(0xFF94A3B8),
  letterSpacing: 0.6,
);

class _SetRow extends StatefulWidget {
  final FitnessStore store;
  final int exerciseIndex;
  final int setIndex;
  final WorkoutSet set;
  final Color accent;

  const _SetRow({
    super.key,
    required this.store,
    required this.exerciseIndex,
    required this.setIndex,
    required this.set,
    required this.accent,
  });

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final TextEditingController _wCtrl;
  late final TextEditingController _rCtrl;

  @override
  void initState() {
    super.initState();
    final disp = widget.store.displayWeightValue(widget.set.weightKg);
    _wCtrl = TextEditingController(
      text: disp == 0 ? '0' : (disp == disp.roundToDouble() ? disp.toStringAsFixed(0) : disp.toStringAsFixed(1)),
    );
    _rCtrl = TextEditingController(text: widget.set.reps.toString());
  }

  @override
  void dispose() {
    _wCtrl.dispose();
    _rCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.set;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(
        color: s.isCompleted
            ? widget.accent.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: InkWell(
              onTap: () {
                final next = SetType
                    .values[(s.type.index + 1) % SetType.values.length];
                widget.store.updateActiveSet(
                  widget.exerciseIndex,
                  widget.setIndex,
                  type: next,
                  autoStartRest: false,
                );
              },
              child: Center(
                child: Text(
                  s.type == SetType.warmup
                      ? 'W'
                      : (s.type == SetType.drop
                          ? 'D'
                          : (s.type == SetType.failure
                              ? 'F'
                              : '${widget.setIndex + 1}')),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: s.type == SetType.warmup
                        ? AppColors.amber
                        : (s.type == SetType.failure
                            ? AppColors.coral
                            : null),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: TextField(
                controller: _wCtrl,
                textAlign: TextAlign.center,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (v) {
                  final parsed = double.tryParse(v) ?? 0;
                  widget.store.updateActiveSet(
                    widget.exerciseIndex,
                    widget.setIndex,
                    weightKg: widget.store.inputWeightToKg(parsed),
                    autoStartRest: false,
                  );
                },
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: TextField(
                controller: _rCtrl,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  final parsed = int.tryParse(v) ?? 0;
                  widget.store.updateActiveSet(
                    widget.exerciseIndex,
                    widget.setIndex,
                    reps: parsed,
                    autoStartRest: false,
                  );
                },
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (s.isPR)
                  const Padding(
                    padding: EdgeInsets.only(right: 2),
                    child: Icon(Icons.emoji_events,
                        size: 16, color: AppColors.amber),
                  ),
                InkWell(
                  onTap: () {
                    final nextDone = !s.isCompleted;
                    widget.store.updateActiveSet(
                      widget.exerciseIndex,
                      widget.setIndex,
                      isCompleted: nextDone,
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: s.isCompleted
                          ? widget.accent
                          : AppColors.borderFor(context),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.check,
                      size: 18,
                      color: s.isCompleted
                          ? const Color(0xFF0A1200)
                          : AppColors.mutedText(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
