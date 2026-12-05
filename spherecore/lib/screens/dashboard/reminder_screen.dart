import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/medicine/reminder_model.dart';
import '../../services/reminder_service.dart';
import '../../themes/app_theme.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/sphere_ui.dart';
import 'add_reminder_dialog.dart';
import 'scan_prescription_screen.dart';

class ReminderScreen extends StatelessWidget {
  const ReminderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      bottomNavigationBar: const AppBottomNav(currentRoute: '/reminders'),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SphereTapScale(
          onTap: () => _showAddOptions(context),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppTheme.obsidian,
              shape: BoxShape.circle,
              boxShadow: AppTheme.darkCardShadow,
            ),
            child: const Icon(Icons.add_rounded, color: AppTheme.volt, size: 28),
          ),
        ),
      ),
      body: SphereAmbientBackground(
        child: StreamBuilder<List<ReminderWithId>>(
          stream: ReminderService.getReminders(),
          builder: (context, snap) {
            final loading = snap.connectionState == ConnectionState.waiting;
            final items = snap.data ?? [];
            final slotsUsed = items.map((e) => e.reminder.slot).toSet().length;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SphereHeroHeader(
                    eyebrow: 'Medication Schedule',
                    title: 'Stay on track\nwith your meds',
                    badgeLabel: '${items.length} Active',
                    badgeIcon: Icons.medication_rounded,
                    actions: [
                      SphereRoundIconButton(
                        tooltip: 'Scan Prescription',
                        icon: Icons.document_scanner_rounded,
                        backgroundColor: AppTheme.primary,
                        iconColor: Colors.white,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ScanPrescriptionScreen(),
                          ),
                        ),
                      ),
                      const AppUserAvatar(onHero: true),
                    ],
                    bottomChild: SphereDarkProgressCard(
                      icon: Icons.inventory_2_rounded,
                      title: 'Dispenser Slots',
                      subtitle: 'Tap to scan a prescription',
                      value: '$slotsUsed/6',
                      valueLabel: 'Slots',
                      progress: (slotsUsed / 6).clamp(0.0, 1.0),
                      ringColor: AppTheme.secondary,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScanPrescriptionScreen(),
                        ),
                      ),
                    ),
                  ),
                ),
                if (loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (items.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyReminders(),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader(
                        'Scheduled Doses',
                        trailing: '${items.length} total',
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _ReminderCard(
                        item: items[index],
                      )
                          .animate()
                          .fadeIn(duration: 280.ms, delay: (index * 40).ms)
                          .slideY(begin: 0.05, end: 0),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

void _showAddOptions(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Add Medication',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            SphereFrostedCard(
              color: AppTheme.lavenderTint,
              padding: const EdgeInsets.all(16),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ScanPrescriptionScreen(),
                  ),
                );
              },
              child: const Row(
                children: [
                  SphereIconBadge(
                    icon: Icons.document_scanner_rounded,
                    color: AppTheme.heroStart,
                    size: 46,
                    iconSize: 22,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan Prescription',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Snap a photo and review auto-extracted doses',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppTheme.labelSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 16, color: AppTheme.labelTertiary),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SphereFrostedCard(
              color: AppTheme.sageTint,
              padding: const EdgeInsets.all(16),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (_) => const AddReminderDialog(),
                );
              },
              child: const Row(
                children: [
                  SphereIconBadge(
                    icon: Icons.edit_note_rounded,
                    color: AppTheme.mint,
                    size: 46,
                    iconSize: 22,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Enter Manually',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Type medicine name, time, and slot yourself',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppTheme.labelSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 16, color: AppTheme.labelTertiary),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReminderCard extends StatelessWidget {
  final ReminderWithId item;

  const _ReminderCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final r = item.reminder;
    return SphereFrostedCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SphereIconBadge(
            icon: Icons.medication_liquid_rounded,
            color: AppTheme.heroStart,
            size: 48,
            iconSize: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.name,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.label,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    SphereStatusPill(
                      label: r.time,
                      backgroundColor: AppTheme.obsidian,
                      textColor: AppTheme.volt,
                      icon: Icons.access_time_rounded,
                    ),
                    SphereStatusPill(
                      label: 'Slot ${r.slot}',
                      backgroundColor: AppTheme.lavenderTint,
                      textColor: AppTheme.heroStart,
                      icon: Icons.inventory_2_rounded,
                    ),
                    SphereStatusPill(
                      label: r.days.join(', '),
                      backgroundColor: AppTheme.sageTint,
                      textColor: AppTheme.labelSecondary,
                      icon: Icons.calendar_month_rounded,
                    ),
                  ],
                ),
                if (r.note != null && r.note!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    r.note!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      color: AppTheme.labelSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_horiz_rounded,
              color: AppTheme.labelSecondary,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onSelected: (v) async {
              if (v == 'edit') {
                showDialog(
                  context: context,
                  builder: (_) => AddReminderDialog(initial: item),
                );
                return;
              }
              final ok = await _confirmDelete(context);
              if (ok) await ReminderService.deleteReminder(item.id);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: AppTheme.danger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Reminder?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AppTheme.danger),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class _EmptyReminders extends StatelessWidget {
  const _EmptyReminders();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 110),
        child: SphereFrostedCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SphereIconBadge(
                icon: Icons.medication_rounded,
                color: AppTheme.mint,
                size: 64,
                iconSize: 30,
              ),
              const SizedBox(height: 18),
              const Text(
                'No Reminders Yet',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Scan a prescription or tap + to add your first dose.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  color: AppTheme.labelSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
