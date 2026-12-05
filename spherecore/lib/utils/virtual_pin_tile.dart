import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/virtual_pin.dart';
import '../services/database_service.dart';
import '../themes/app_theme.dart';
import '../utils/toast.dart';
import '../widgets/sphere_ui.dart';

class VirtualPinTile extends StatelessWidget {
  final VirtualPin pin;
  final VoidCallback? onLongPress;

  const VirtualPinTile({super.key, required this.pin, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final active = pin.state;
    return SphereFrostedCard(
      onLongPress: onLongPress,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      radius: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SphereIconBadge(
            icon: active ? Icons.power_rounded : Icons.power_settings_new_rounded,
            color: active ? AppTheme.badgeOrange : AppTheme.pillDark,
            size: 42,
            iconSize: 19,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pin.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    SphereStatusPill(
                      label: active ? 'Good' : 'Standby',
                      backgroundColor: active
                          ? AppTheme.pillDark
                          : Colors.white.withValues(alpha: 0.6),
                      textColor: active ? Colors.white : AppTheme.labelSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pin ${pin.pin}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.labelSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: active,
            onChanged: (value) {
              HapticFeedback.lightImpact();
              DatabaseService.togglePinState(pin.id, value);
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_horiz_rounded,
              color: AppTheme.labelSecondary,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onSelected: (value) => _handleMenu(context, value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit_label', child: Text('Edit Label')),
              PopupMenuItem(value: 'edit_pin', child: Text('Edit Pin')),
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

  Future<void> _handleMenu(BuildContext context, String action) async {
    switch (action) {
      case 'edit_label':
        final label = await _editDialog(context, 'Edit Label', pin.label);
        if (label != null && label.trim().isNotEmpty) {
          await DatabaseService.updatePin(pin.id, {'label': label.trim()});
          showSuccessToast('Label updated.');
        }
        return;
      case 'edit_pin':
        final value =
            await _editDialog(context, 'Edit Pin Number', pin.pin.toString());
        final num = int.tryParse(value ?? '');
        if (num == null) {
          showErrorToast('Invalid pin number.');
          return;
        }
        await DatabaseService.updatePin(pin.id, {'pin': num});
        showSuccessToast('Pin number updated.');
        return;
      case 'delete':
        final confirm = await _deleteConfirm(context);
        if (confirm) {
          await DatabaseService.deletePin(pin.id);
          showSuccessToast('Pin deleted.');
        }
        return;
    }
  }

  Future<String?> _editDialog(
      BuildContext context, String title, String initial) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<bool> _deleteConfirm(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Pin'),
            content: const Text('Are you sure you want to delete this pin?'),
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
