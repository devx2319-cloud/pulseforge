import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fitness_charts.dart';

class NutritionScreen extends StatefulWidget {
  final FitnessStore store;

  const NutritionScreen({super.key, required this.store});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final dateKey = formatDateKey(_selectedDate);
    final macros = widget.store.macroTotalsForDate(dateKey);
    final logs = widget.store.nutritionForDate(dateKey);
    final burned = widget.store.cardioCaloriesForDate(dateKey);
    final isToday = dateKey == formatDateKey(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Header + Date picker
        Row(
          children: [
            const Expanded(
              child: Text(
                'Nutrition',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5),
              ),
            ),
            IconButton(
              onPressed: () => setState(() =>
                  _selectedDate = _selectedDate.subtract(const Duration(days: 1))),
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              isToday ? 'Today' : DateFormat('d MMM').format(_selectedDate),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            IconButton(
              onPressed: isToday
                  ? null
                  : () => setState(() =>
                      _selectedDate = _selectedDate.add(const Duration(days: 1))),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Calorie & Macro Overview Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardFor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Row(
            children: [
              CalorieRingChart(
                consumed: (macros['calories'] ?? 0).round(),
                goal: widget.store.profile.dailyCalorieGoal,
                burned: burned,
                size: 128,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    MacroProgressBar(
                      label: 'Protein',
                      current: macros['protein'] ?? 0,
                      goal: widget.store.profile.proteinGoalG,
                      color: AppColors.emerald,
                    ),
                    const SizedBox(height: 10),
                    MacroProgressBar(
                      label: 'Carbs',
                      current: macros['carbs'] ?? 0,
                      goal: widget.store.profile.carbsGoalG,
                      color: AppColors.cyan,
                    ),
                    const SizedBox(height: 10),
                    MacroProgressBar(
                      label: 'Fat',
                      current: macros['fat'] ?? 0,
                      goal: widget.store.profile.fatGoalG,
                      color: AppColors.amber,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Goal ${widget.store.profile.dailyCalorieGoal} kcal',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.mutedText(context)),
                        ),
                        Text(
                          'Eaten ${(macros['calories'] ?? 0).round()}',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.mutedText(context),
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Quick Add Buttons
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    _showFoodPicker(context, dateKey, MealType.lunch),
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Add Food'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showCustomFoodSheet(context, dateKey),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('Custom Food'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Meal Sections
        ...MealType.values.map((meal) {
          final mealLogs = logs.where((l) => l.mealType == meal).toList();
          final mealKcal = mealLogs.fold<int>(0, (sum, l) => sum + l.calories);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: AppColors.cardFor(context),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppColors.borderFor(context)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 10, 8, 8),
                    child: Row(
                      children: [
                        Icon(_mealIcon(meal),
                            size: 20, color: _mealColor(meal)),
                        const SizedBox(width: 8),
                        Text(
                          meal.label,
                          style: const TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$mealKcal kcal',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mutedText(context),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Add to ${meal.label}',
                          onPressed: () =>
                              _showFoodPicker(context, dateKey, meal),
                          icon: const Icon(Icons.add_circle_outline, size: 22),
                        ),
                      ],
                    ),
                  ),
                  if (mealLogs.isNotEmpty) ...[
                    Divider(height: 1, color: AppColors.borderFor(context)),
                    ...mealLogs.map((l) => ListTile(
                          dense: true,
                          title: Text(
                            l.foodName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${l.servings == l.servings.roundToDouble() ? l.servings.toInt() : l.servings}× ${l.servingLabel} · P ${l.proteinG.round()}g  C ${l.carbsG.round()}g  F ${l.fatG.round()}g',
                            style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.mutedText(context)),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${l.calories}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 13.5),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 17),
                                onPressed: () =>
                                    widget.store.deleteNutritionLog(l.id),
                              ),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  IconData _mealIcon(MealType m) {
    switch (m) {
      case MealType.breakfast:
        return Icons.wb_sunny_outlined;
      case MealType.lunch:
        return Icons.restaurant_outlined;
      case MealType.dinner:
        return Icons.nights_stay_outlined;
      case MealType.snack:
        return Icons.cookie_outlined;
    }
  }

  Color _mealColor(MealType m) {
    switch (m) {
      case MealType.breakfast:
        return AppColors.amber;
      case MealType.lunch:
        return AppColors.emerald;
      case MealType.dinner:
        return AppColors.violet;
      case MealType.snack:
        return AppColors.cyan;
    }
  }

  Future<void> _showFoodPicker(
      BuildContext context, String dateKey, MealType defaultMeal) async {
    String query = '';
    String category = 'All';
    MealType selectedMeal = defaultMeal;
    final categories = ['All', 'Indian', 'Protein', 'Carbs', 'Dairy', 'Fruit', 'Fats', 'Snacks'];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.84,
        maxChildSize: 0.94,
        builder: (ctx, scrollCtrl) => StatefulBuilder(
          builder: (ctx, setState) {
            final foods = widget.store.allFoods.where((f) {
              final catOk = category == 'All' || f.category == category;
              final qOk = query.isEmpty ||
                  f.name.toLowerCase().contains(query.toLowerCase());
              return catOk && qOk;
            }).toList();

            return Column(
              children: [
                const SizedBox(height: 12),
                Text('Log to ${selectedMeal.label}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: MealType.values.map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m.label),
                          selected: selectedMeal == m,
                          onSelected: (_) => setState(() => selectedMeal = m),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search Indian & global foods...',
                    ),
                  ),
                ),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: categories.map((c) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(c, style: const TextStyle(fontSize: 11.5)),
                          selected: category == c,
                          onSelected: (_) => setState(() => category = c),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: foods.length,
                    itemBuilder: (_, i) {
                      final f = foods[i];
                      return ListTile(
                        title: Text(f.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${f.servingLabel} · P ${f.proteinG}g  C ${f.carbsG}g  F ${f.fatG}g',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          '${f.calories} kcal',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _confirmServings(context, f, dateKey, selectedMeal);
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

  Future<void> _confirmServings(BuildContext context, FoodItem food,
      String dateKey, MealType mealType) async {
    double servings = 1.0;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(food.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Serving: ${food.servingLabel}'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Servings',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('${servings.toStringAsFixed(1)}×',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentFor(context),
                      )),
                ],
              ),
              Slider(
                min: 0.5,
                max: 5.0,
                divisions: 9,
                value: servings,
                onChanged: (v) => setState(() => servings = v),
              ),
              Text(
                '${(food.calories * servings).round()} kcal · P ${(food.proteinG * servings).round()}g · C ${(food.carbsG * servings).round()}g · F ${(food.fatG * servings).round()}g',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                widget.store.logFoodItem(
                  food: food,
                  dateKey: dateKey,
                  mealType: mealType,
                  servings: servings,
                );
                Navigator.pop(ctx);
              },
              child: Text('Add to ${mealType.label}'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCustomFoodSheet(
      BuildContext context, String dateKey) async {
    final nameCtrl = TextEditingController();
    final srvCtrl = TextEditingController(text: '1 bowl');
    final calCtrl = TextEditingController();
    final pCtrl = TextEditingController(text: '0');
    final cCtrl = TextEditingController(text: '0');
    final fCtrl = TextEditingController(text: '0');
    MealType mealType = MealType.lunch;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Create & Log Custom Food',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Food name'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: srvCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Serving size'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: calCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Calories (kcal)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Protein (g)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: cCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Carbs (g)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(labelText: 'Fat (g)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: MealType.values.map((m) {
                    return ChoiceChip(
                      label: Text(m.label),
                      selected: mealType == m,
                      onSelected: (_) => setState(() => mealType = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      final cal = int.tryParse(calCtrl.text.trim()) ?? 0;
                      if (name.isEmpty || cal <= 0) return;
                      final food = FoodItem(
                        id: 'cf_${DateTime.now().microsecondsSinceEpoch}',
                        name: name,
                        servingLabel: srvCtrl.text.trim().isEmpty
                            ? '1 serving'
                            : srvCtrl.text.trim(),
                        calories: cal,
                        proteinG: double.tryParse(pCtrl.text.trim()) ?? 0,
                        carbsG: double.tryParse(cCtrl.text.trim()) ?? 0,
                        fatG: double.tryParse(fCtrl.text.trim()) ?? 0,
                        category: 'Custom',
                        isCustom: true,
                      );
                      widget.store.addCustomFood(food);
                      widget.store.logFoodItem(
                        food: food,
                        dateKey: dateKey,
                        mealType: mealType,
                      );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save & Log'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
