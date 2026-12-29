import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import 'steps_screen.dart';

class ProfileScreen extends StatelessWidget {
  final FitnessStore store;

  const ProfileScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final p = store.profile;
    final accent = AppColors.accentFor(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        const Text(
          'Profile & Sync',
          style: TextStyle(
              fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
        const SizedBox(height: 14),

        // Account & Cloud Sync Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardFor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: accent.withValues(alpha: 0.16),
                    child: Icon(Icons.person_rounded, color: accent, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.displayName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          store.isSignedInToCloud
                              ? (store.firebaseUser?.email ?? 'Cloud Guest')
                              : (p.email.isNotEmpty
                                  ? p.email
                                  : 'Local-first mode (free forever)'),
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.mutedText(context)),
                        ),
                      ],
                    ),
                  ),
                  _SyncBadge(state: store.syncState, ready: store.isFirebaseReady),
                ],
              ),
              const SizedBox(height: 14),
              if (!store.isFirebaseReady)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.cyan.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.cloud_outlined,
                          color: AppColors.cyan, size: 19),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'All your workouts, meals, habits & metrics are saved locally right now. To enable free cross-device cloud sync, connect your Firebase Spark project using FIREBASE_SETUP.md.',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                )
              else if (store.isSignedInToCloud)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: store.syncFromCloud,
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('Sync Now'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: store.signOutCloud,
                      child: const Text('Sign Out'),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _showAuthSheet(context),
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text('Sign In / Create Account'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        final err = await store.continueAsGuestCloud();
                        if (err != null && context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(err)));
                        }
                      },
                      child: const Text('Guest'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Database & Sensor Engine Status
        const Text(
          'Database & Sensor Engine',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.cardFor(context),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.borderFor(context)),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.storage_rounded,
                    color: AppColors.emerald),
                title: Text(store.dbEngineName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  'Steps rows: ${store.tableCounts['daily_steps_log'] ?? store.stepHistory.length} · Events: ${store.tableCounts['activity_events'] ?? store.activityEvents.length} · Workouts: ${store.workouts.length}',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.mutedText(context)),
                ),
              ),
              Divider(height: 1, color: AppColors.borderFor(context)),
              ListTile(
                leading: const Icon(Icons.sensors_rounded,
                    color: AppColors.cyan),
                title: const Text('Live Step Counter Sensor',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  store.stepSensor.statusMessage,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.mutedText(context)),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StepsScreen(store: store),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Preferences
        const Text(
          'Preferences',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.cardFor(context),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.borderFor(context)),
          ),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark Athletic Theme',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                value: p.darkMode,
                onChanged: (_) => store.toggleDarkMode(),
              ),
              Divider(height: 1, color: AppColors.borderFor(context)),
              ListTile(
                leading: const Icon(Icons.straighten),
                title: const Text('Weight Unit',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'kg', label: Text('kg')),
                    ButtonSegment(value: 'lb', label: Text('lb')),
                  ],
                  selected: {p.unitSystem},
                  onSelectionChanged: (sel) =>
                      store.updateProfile(p.copyWith(unitSystem: sel.first)),
                ),
              ),
              Divider(height: 1, color: AppColors.borderFor(context)),
              ListTile(
                leading: const Icon(Icons.track_changes),
                title: const Text('Edit Daily Goals & Body Profile',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '${p.dailyCalorieGoal} kcal · ${p.proteinGoalG}g P · ${(p.waterGoalMl / 1000).toStringAsFixed(1)}L · ${p.stepsGoal} steps',
                  style: TextStyle(
                      fontSize: 12, color: AppColors.mutedText(context)),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showGoalsSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Data Ownership
        const Text(
          'Your Data (Free & Portable)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.cardFor(context),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppColors.borderFor(context)),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Copy Full Backup (JSON)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Export all workouts, meals & metrics',
                    style: TextStyle(fontSize: 12)),
                onTap: () async {
                  await Clipboard.setData(
                      ClipboardData(text: store.exportJsonString()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Fitness backup copied as JSON!')),
                    );
                  }
                },
              ),
              Divider(height: 1, color: AppColors.borderFor(context)),
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Restore Sample Demo Data',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () async {
                  await store.restoreStarterDemoData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Demo data restored.')),
                    );
                  }
                },
              ),
              Divider(height: 1, color: AppColors.borderFor(context)),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined,
                    color: AppColors.coral),
                title: const Text('Clear All Local Data',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: AppColors.coral)),
                onTap: () => _confirmClear(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            'PulseForge v1.0 · 100% Free & Open Fitness Suite',
            style: TextStyle(
                fontSize: 11.5, color: AppColors.mutedText(context)),
          ),
        ),
      ],
    );
  }

  Future<void> _showGoalsSheet(BuildContext context) async {
    final p = store.profile;
    final nameCtrl = TextEditingController(text: p.displayName);
    final heightCtrl = TextEditingController(text: p.heightCm.toStringAsFixed(0));
    final targetWCtrl = TextEditingController(
        text: store.displayWeightValue(p.targetWeightKg).toStringAsFixed(1));
    final calCtrl = TextEditingController(text: p.dailyCalorieGoal.toString());
    final proCtrl = TextEditingController(text: p.proteinGoalG.toString());
    final carbCtrl = TextEditingController(text: p.carbsGoalG.toString());
    final fatCtrl = TextEditingController(text: p.fatGoalG.toString());
    final waterCtrl = TextEditingController(text: p.waterGoalMl.toString());
    final stepsCtrl = TextEditingController(text: p.stepsGoal.toString());
    final sleepCtrl = TextEditingController(text: p.sleepGoalHours.toString());

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Daily Goals & Profile',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Display name'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: heightCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Height (cm)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: targetWCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: 'Target wt (${store.weightUnit})'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: calCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Calories (kcal)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: proCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Protein (g)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: carbCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Carbs (g)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: fatCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Fat (g)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: waterCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Water (ml)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: stepsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Steps'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: sleepCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Sleep (hrs)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final parsedTarget =
                        double.tryParse(targetWCtrl.text.trim()) ??
                            store.displayWeightValue(p.targetWeightKg);
                    store.updateProfile(p.copyWith(
                      displayName: nameCtrl.text.trim().isEmpty
                          ? 'Athlete'
                          : nameCtrl.text.trim(),
                      heightCm: (double.tryParse(heightCtrl.text) ?? p.heightCm)
                          .clamp(50, 260),
                      targetWeightKg:
                          store.inputWeightToKg(parsedTarget).clamp(25, 300),
                      dailyCalorieGoal:
                          (int.tryParse(calCtrl.text) ?? p.dailyCalorieGoal)
                              .clamp(800, 8000),
                      proteinGoalG:
                          (int.tryParse(proCtrl.text) ?? p.proteinGoalG)
                              .clamp(20, 500),
                      carbsGoalG: (int.tryParse(carbCtrl.text) ?? p.carbsGoalG)
                          .clamp(20, 1000),
                      fatGoalG: (int.tryParse(fatCtrl.text) ?? p.fatGoalG)
                          .clamp(10, 300),
                      waterGoalMl:
                          (int.tryParse(waterCtrl.text) ?? p.waterGoalMl)
                              .clamp(500, 10000),
                      stepsGoal: (int.tryParse(stepsCtrl.text) ?? p.stepsGoal)
                          .clamp(1000, 100000),
                      sleepGoalHours:
                          (double.tryParse(sleepCtrl.text) ?? p.sleepGoalHours)
                              .clamp(3, 14),
                    ));
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save Goals'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAuthSheet(BuildContext context) async {
    bool isSignUp = false;
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? errorMsg;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isSignUp ? 'Create Free Account' : 'Sign In to Cloud Sync',
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                if (isSignUp) ...[
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(errorMsg!,
                      style: const TextStyle(color: AppColors.coral)),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final err = isSignUp
                          ? await store.signUpWithEmail(
                              nameCtrl.text, emailCtrl.text, passCtrl.text)
                          : await store.signInWithEmail(
                              emailCtrl.text, passCtrl.text);
                      if (err != null) {
                        setState(() => errorMsg = err);
                      } else if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                    },
                    child: Text(isSignUp ? 'Create Account' : 'Sign In'),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => isSignUp = !isSignUp),
                  child: Text(isSignUp
                      ? 'Already have an account? Sign In'
                      : 'Need an account? Sign Up Free'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
            'This removes all locally saved workouts, nutrition logs, cardio, habits, and body metrics.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.clearAllData();
    }
  }
}

class _SyncBadge extends StatelessWidget {
  final SyncState state;
  final bool ready;

  const _SyncBadge({required this.state, required this.ready});

  @override
  Widget build(BuildContext context) {
    final (label, color) = !ready
        ? ('Local', AppColors.cyan)
        : switch (state) {
            SyncState.synced => ('Synced', AppColors.emerald),
            SyncState.syncing => ('Syncing', AppColors.amber),
            SyncState.error => ('Offline', AppColors.coral),
            SyncState.localOnly => ('Local', AppColors.cyan),
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
