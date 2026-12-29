import 'package:flutter/material.dart';

import '../services/fitness_store.dart';
import '../theme/app_theme.dart';

String formatTimerSeconds(int totalSeconds) {
  final mins = totalSeconds ~/ 60;
  final secs = totalSeconds % 60;
  return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

class RestTimerSheet extends StatelessWidget {
  final FitnessStore store;

  const RestTimerSheet({super.key, required this.store});

  static Future<void> show(BuildContext context, FitnessStore store) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ListenableBuilder(
        listenable: store,
        builder: (_, _) => RestTimerSheet(store: store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(context);
    final remaining = store.restRemainingSec;
    final total = store.restTotalSec > 0 ? store.restTotalSec : 90;
    final progress = (remaining / total).clamp(0.0, 1.0);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderFor(context),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Rest Timer',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: AppColors.borderFor(context),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Text(
                    formatTimerSeconds(remaining),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => store.adjustRestTimer(-15),
                  child: const Text('-15s'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: store.hasActiveRest
                      ? store.togglePauseRestTimer
                      : () => store.startRestTimer(store.restTotalSec),
                  icon: Icon(
                    store.isRestRunning ? Icons.pause : Icons.play_arrow,
                  ),
                  label: Text(
                    store.isRestRunning
                        ? 'Pause'
                        : (store.hasActiveRest ? 'Resume' : 'Start'),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => store.adjustRestTimer(15),
                  child: const Text('+15s'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [45, 60, 90, 120, 180].map((sec) {
                final label = sec >= 60 && sec % 60 == 0
                    ? '${sec ~/ 60}m'
                    : '${sec}s';
                return ActionChip(
                  label: Text(label),
                  onPressed: () => store.startRestTimer(sec),
                );
              }).toList(),
            ),
            if (store.hasActiveRest) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: store.stopRestTimer,
                child: const Text('Reset / Skip Rest'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
