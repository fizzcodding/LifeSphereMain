import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/virtual_pin.dart';
import '../../providers/pin_provider.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../themes/app_theme.dart';
import '../../utils/toast.dart';
import '../../utils/virtual_pin_tile.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/sphere_ui.dart';
import 'add_pin_dialog.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  void _showEditSheet(VirtualPin pin) {
    final labelCtrl = TextEditingController(text: pin.label);
    final pinCtrl = TextEditingController(text: pin.pin.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GlassSheet(
        child: Padding(
          padding: EdgeInsets.only(
            left: 22,
            right: 22,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: AppTheme.separator,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const Text(
                'Edit Device',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: labelCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Label'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pin Number'),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final label = labelCtrl.text.trim();
                        final num = int.tryParse(pinCtrl.text.trim());
                        if (label.isEmpty || num == null) {
                          showErrorToast('Invalid inputs.');
                          return;
                        }
                        try {
                          await DatabaseService.updatePinD(pin.id, label, num);
                          if (ctx.mounted) Navigator.pop(ctx);
                          showSuccessToast('Saved.');
                        } catch (_) {
                          showErrorToast('Could not save.');
                        }
                      },
                      child: const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showActionsSheet(VirtualPin pin) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheet) => _GlassSheet(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.separator,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Text(
                  pin.label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.labelSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                _SheetAction(
                  icon: Icons.edit_rounded,
                  label: 'Edit Device',
                  onTap: () {
                    Navigator.pop(sheet);
                    _showEditSheet(pin);
                  },
                ),
                const SizedBox(height: 8),
                _SheetAction(
                  icon: Icons.delete_rounded,
                  label: 'Delete Device',
                  destructive: true,
                  onTap: () async {
                    Navigator.pop(sheet);
                    await DatabaseService.deletePin(pin.id);
                    showSuccessToast('Deleted.');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleGps() async {
    if (LocationService.isTracking) {
      LocationService.stopTracking();
      showSuccessToast('GPS stopped.');
    } else {
      final ok = await LocationService.startTracking();
      ok
          ? showSuccessToast('GPS tracking on.')
          : showErrorToast('GPS failed to start.');
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pinAsync = ref.watch(pinProvider);
    final gpsOn = LocationService.isTracking;

    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SphereTapScale(
          onTap: () => showDialog(
            context: context,
            builder: (_) => const AddPinDialog(),
          ),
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
      bottomNavigationBar: const AppBottomNav(currentRoute: '/dashboard'),
      body: SphereAmbientBackground(
        child: pinAsync.when(
          data: (pins) {
            final activeCount = pins.where((p) => p.state).length;
            final ratio = pins.isEmpty ? 0.0 : activeCount / pins.length;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SphereHeroHeader(
                    eyebrow: 'SphereCore Hub',
                    title: 'Your smart home\nsnapshot for today',
                    badgeLabel: gpsOn ? 'GPS Live' : 'Connected',
                    badgeIcon: gpsOn
                        ? Icons.my_location_rounded
                        : Icons.bolt_rounded,
                    actions: [
                      SphereRoundIconButton(
                        tooltip: gpsOn ? 'Stop GPS' : 'Start GPS',
                        icon: gpsOn
                            ? Icons.location_on_rounded
                            : Icons.location_off_rounded,
                        backgroundColor: gpsOn
                            ? AppTheme.secondary
                            : Colors.white.withValues(alpha: 0.62),
                        iconColor: gpsOn ? Colors.white : AppTheme.primary,
                        onTap: _toggleGps,
                      ),
                      const AppLogoutButton(onHero: true),
                    ],
                    bottomChild: SphereDarkProgressCard(
                      icon: Icons.devices_other_rounded,
                      title: 'Active Devices',
                      subtitle: pins.isEmpty
                          ? 'Add a virtual pin to begin'
                          : '$activeCount of ${pins.length} running now',
                      value: '$activeCount/${pins.length}',
                      valueLabel: 'Active',
                      progress: ratio,
                      ringColor: AppTheme.secondary,
                    ),
                  ),
                ),
                if (pins.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader(
                        'Your Devices',
                        trailing: '${pins.length} total',
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    sliver: SliverList.separated(
                      itemCount: pins.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final pin = pins[index];
                        return VirtualPinTile(
                          pin: pin,
                          onLongPress: () => _showActionsSheet(pin),
                        )
                            .animate()
                            .fadeIn(duration: 280.ms, delay: (index * 40).ms)
                            .slideY(begin: 0.06, end: 0);
                      },
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          error: (_, _) => const Center(
            child: Text(
              'Could not load devices.',
              style: TextStyle(color: AppTheme.labelSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassSheet extends StatelessWidget {
  final Widget child;

  const _GlassSheet({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppTheme.radiusXl),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusXl),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppTheme.danger : AppTheme.label;
    return SphereFrostedCard(
      onTap: onTap,
      color: destructive
          ? AppTheme.danger.withValues(alpha: 0.08)
          : AppTheme.background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      radius: 20,
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
                icon: Icons.grid_view_rounded,
                color: AppTheme.heroStart,
                size: 64,
                iconSize: 30,
              ),
              const SizedBox(height: 18),
              const Text(
                'No Devices Yet',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tap the + button to add your first virtual pin.',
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
