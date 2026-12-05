import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/member.dart';
import '../../services/members_service.dart';
import '../../themes/app_theme.dart';
import '../../utils/toast.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/sphere_ui.dart';
import 'add_member_dialog.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final _svc = MembersService();
  final _ipCtrl = TextEditingController();
  List<Member> _members = [];
  bool _loading = false;
  bool _ipSet = false;

  @override
  void initState() {
    super.initState();
    _loadIp();
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadIp() async {
    final ip = await _svc.getSavedIp();
    if (ip == null || ip.isEmpty) return;
    setState(() {
      _ipCtrl.text = ip;
      _ipSet = true;
    });
    _fetch();
  }

  Future<void> _saveIp() async {
    final ip = _ipCtrl.text.trim();
    if (ip.isEmpty) {
      showErrorToast('Server IP cannot be empty.');
      return;
    }
    await _svc.saveIp(ip);
    setState(() => _ipSet = true);
    showSuccessToast('Server IP saved.');
    _fetch();
  }

  Future<void> _fetch() async {
    if (!_ipSet) return;
    setState(() => _loading = true);
    try {
      final members = await _svc.getMembers();
      if (mounted) setState(() => _members = members);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAdd() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const AddMemberDialog(),
    );
    if (result == true) _fetch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      bottomNavigationBar: const AppBottomNav(currentRoute: '/members'),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SphereTapScale(
          onTap: _ipSet ? _openAdd : null,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: _ipSet ? AppTheme.obsidian : AppTheme.labelQuaternary,
              shape: BoxShape.circle,
              boxShadow: _ipSet ? AppTheme.darkCardShadow : null,
            ),
            child: Icon(
              Icons.person_add_alt_1_rounded,
              color: _ipSet ? AppTheme.volt : Colors.white,
              size: 26,
            ),
          ),
        ),
      ),
      body: SphereAmbientBackground(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SphereHeroHeader(
                eyebrow: 'EntryGuard Faces',
                title: 'Trusted household\n& family access',
                badgeLabel: _ipSet ? '${_members.length} Enrolled' : 'Setup Needed',
                badgeIcon: _ipSet ? Icons.verified_user_rounded : Icons.lan_rounded,
                actions: [
                  if (_ipSet)
                    SphereRoundIconButton(
                      tooltip: 'Refresh',
                      icon: Icons.refresh_rounded,
                      onTap: _fetch,
                    ),
                  const AppUserAvatar(onHero: true),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              sliver: SliverToBoxAdapter(child: _buildIpInput()),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_members.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmpty(),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    'Enrolled People',
                    trailing: '${_members.length} profiles',
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final m = _members[index];
                      return _MemberCard(
                        member: m,
                        onDelete: () async {
                          final ok = await _svc.removeMember(m.id);
                          ok
                              ? showSuccessToast('Member removed.')
                              : showErrorToast('Failed to remove member.');
                          _fetch();
                        },
                      )
                          .animate()
                          .fadeIn(duration: 280.ms, delay: (index * 40).ms)
                          .scale(
                            begin: const Offset(0.95, 0.95),
                            end: const Offset(1, 1),
                          );
                    },
                    childCount: _members.length,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIpInput() {
    return SphereFrostedCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _ipCtrl,
              decoration: const InputDecoration(
                labelText: 'EntryGuard Server IP',
                hintText: '192.168.0.105:5000',
                prefixIcon: Icon(Icons.dns_rounded),
                isDense: true,
              ),
              onChanged: (_) => setState(() => _ipSet = false),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: ElevatedButton(
              onPressed: _saveIp,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 110),
        child: SphereFrostedCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SphereIconBadge(
                icon: Icons.people_alt_rounded,
                color: AppTheme.heroStart,
                size: 64,
                iconSize: 30,
              ),
              const SizedBox(height: 18),
              Text(
                _ipSet ? 'No members added yet' : 'Server not configured',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _ipSet
                    ? 'Tap the add button below to enroll a household face.'
                    : 'Enter your EntryGuard server IP above to load members.',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  color: AppTheme.labelSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final Member member;
  final VoidCallback onDelete;

  const _MemberCard({required this.member, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final roleColor = _roleColor(member.role);
    return SphereFrostedCard(
      color: AppTheme.sageTint.withValues(alpha: 0.72),
      padding: const EdgeInsets.all(14),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: roleColor.withValues(alpha: 0.55),
                      width: 2.2,
                    ),
                  ),
                  child: ClipOval(
                    child: Container(
                      color: AppTheme.surface,
                      child: member.imageUrl == null
                          ? Icon(Icons.person_rounded,
                              size: 40, color: roleColor)
                          : Image.network(
                              member.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person_rounded,
                                size: 40,
                                color: roleColor,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  member.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.label,
                  ),
                ),
                const SizedBox(height: 8),
                SphereStatusPill(
                  label: member.role,
                  backgroundColor: roleColor.withValues(alpha: 0.14),
                  textColor: roleColor,
                  dotColor: roleColor,
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SphereRoundIconButton(
              icon: Icons.delete_outline_rounded,
              backgroundColor: AppTheme.surface,
              iconColor: AppTheme.danger,
              size: 32,
              iconSize: 16,
              onTap: () => _confirmDelete(context),
            ),
          ),
        ],
      ),
    );
  }

  Color _roleColor(String role) {
    return switch (role) {
      'Household' => AppTheme.heroStart,
      'Guest' => AppTheme.mint,
      'Relative' => AppTheme.coral,
      _ => AppTheme.labelSecondary,
    };
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Member?'),
        content: Text('Remove ${member.name} from your household?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDelete();
            },
            child: const Text(
              'Remove',
              style: TextStyle(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
  }
}
