import 'package:flutter/material.dart';
import '../../services/health_service.dart';
import '../../themes/app_theme.dart';
import '../../utils/toast.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/sphere_ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _svc = HealthService();
  DateTime? _birthDate;
  int? _age;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final profile = await _svc.getUserProfile();
    if (profile != null) {
      _nameCtrl.text = profile['name'] ?? '';
      _phoneCtrl.text = profile['phonetag'] ?? '';
      final bd = profile['birthDate'];
      if (bd != null) {
        _birthDate = DateTime.parse(bd);
        _age = _calcAge(_birthDate!);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  int _calcAge(DateTime date) {
    final now = DateTime.now();
    var age = now.year - date.year;
    if (now.month < date.month ||
        (now.month == date.month && now.day < date.day)) {
      age--;
    }
    return age;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked == null || picked == _birthDate) return;
    setState(() {
      _birthDate = picked;
      _age = _calcAge(picked);
    });
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _birthDate == null) {
      showErrorToast('Please enter name and birth date');
      return;
    }
    await _svc.updateProfile(
      _nameCtrl.text.trim(),
      _birthDate!.toIso8601String(),
      _phoneCtrl.text.trim(),
    );
    if (!mounted) return;
    showSuccessToast('Profile saved.');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      bottomNavigationBar: const AppBottomNav(currentRoute: '/profile'),
      body: SphereAmbientBackground(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SphereHeroHeader(
                eyebrow: 'LifeSphere Account',
                title: _nameCtrl.text.trim().isEmpty
                    ? 'Your personal\ncare profile'
                    : 'Hi, ${_nameCtrl.text.trim()}',
                badgeLabel: _age != null ? 'Age $_age' : 'Profile Setup',
                badgeIcon: Icons.badge_rounded,
                actions: const [AppLogoutButton(onHero: true)],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SphereFrostedCard(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  SphereIconBadge(
                                    icon: Icons.person_rounded,
                                    color: AppTheme.primary,
                                    size: 44,
                                    iconSize: 21,
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    'Personal Details',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              TextField(
                                controller: _nameCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(Icons.person_rounded),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _phoneCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Phonetag',
                                  hintText: 'Enter BLE UUID',
                                  prefixIcon: Icon(Icons.bluetooth_rounded),
                                ),
                              ),
                              const SizedBox(height: 14),
                              SphereTapScale(
                                onTap: _pickDate,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 15,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    border: Border.all(
                                      color: AppTheme.border,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 20,
                                        color: AppTheme.secondary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _birthDate == null
                                              ? 'Select Birth Date'
                                              : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.ink,
                                          ),
                                        ),
                                      ),
                                      if (_age != null)
                                        SphereStatusPill(
                                          label: 'Age $_age',
                                          backgroundColor: AppTheme.primary,
                                          textColor: Colors.white,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _save,
                                  icon: const Icon(Icons.check_rounded, size: 20),
                                  label: const Text('Save Profile'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
