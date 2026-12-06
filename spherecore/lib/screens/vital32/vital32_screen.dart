import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/health_service.dart';
import '../../themes/app_theme.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/sphere_ui.dart';
import '../../widgets/vital_charts.dart';

class Vital32Screen extends StatefulWidget {
  const Vital32Screen({super.key});

  @override
  State<Vital32Screen> createState() => _Vital32ScreenState();
}

class _Vital32ScreenState extends State<Vital32Screen> {
  final _svc = HealthService();
  final Map<String, TextEditingController> _dietCtrls = {
    'breakfast': TextEditingController(),
    'lunch': TextEditingController(),
    'dinner': TextEditingController(),
  };
  bool _genAI = false;

  @override
  void dispose() {
    for (final c in _dietCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppTheme.sageDeep,
      extendBody: true,
      bottomNavigationBar: const AppBottomNav(currentRoute: '/vital32'),
      body: SphereAmbientBackground(
        child: StreamBuilder(
          stream: _svc.vitalsStream(),
          builder: (context, snap) {
            final data = _asMap(snap.data?.snapshot.value);
            final steps = _val(data, 'steps');
            final hr = _val(data, 'hr');
            final spo2 = _val(data, 'spo2');
            final temp = _doubleVal(data, 'temp');
            final hydration = _val(data, 'hydration');
            final tips = _asStringList(data['aiSuggestions']);
            final diet = _asMap(data['diet']);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, topPad + 12, 20, 14),
                    child: Row(
                      children: [
                        SphereRoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.pushReplacementNamed(
                            context,
                            '/dashboard',
                          ),
                        ),
                        const Expanded(
                          child: Text(
                            'Statistic',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const AppUserAvatar(onHero: true),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                  sliver: SliverList.list(
                    children: [
                      VitalBarChartCard(
                        steps: steps,
                        hydration: hydration,
                        hr: hr,
                      ),
                      const SectionHeader('Recent vitals', trailing: 'See all'),
                      VitalGaugeCard(hr: hr, spo2: spo2, temp: temp),
                      const SectionHeader("Today's stats", trailing: 'View more'),
                      Row(
                        children: [
                          Expanded(
                            child: _statTile(
                              title: 'Step to walk',
                              value: '$steps',
                              unit: 'steps',
                              status: steps >= 5000 ? 'Good' : 'Average',
                              icon: Icons.directions_walk_rounded,
                              badgeColor: AppTheme.badgeOrange,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _statTile(
                              title: 'Water intake',
                              value: '$hydration',
                              unit: 'ML',
                              status: hydration >= 2000 ? 'Good' : 'Average',
                              icon: Icons.water_drop_rounded,
                              badgeColor: AppTheme.badgeAmber,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _hydrationControls(hydration),
                      const SizedBox(height: 8),
                      _aiInsights(tips),
                      const SizedBox(height: 8),
                      _dietSection(diet),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Map _asMap(dynamic v) => v is Map ? v : const {};

  List<String> _asStringList(dynamic v) {
    if (v is List) {
      return v
          .where((e) => e != null && e.toString().trim().isNotEmpty)
          .map((e) => e.toString())
          .toList();
    }
    if (v is Map) {
      return v.values
          .where((e) => e != null && e.toString().trim().isNotEmpty)
          .map((e) => e.toString())
          .toList();
    }
    return const [];
  }

  double _doubleVal(Map data, String key) {
    final v = data[key];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    if (v is Map) {
      final c = v['currently'];
      if (c is num) return c.toDouble();
      if (c is String) return double.tryParse(c) ?? 0.0;
    }
    return 0.0;
  }

  int _val(Map data, String key) => _doubleVal(data, key).round();

  Widget _statTile({
    required String title,
    required String value,
    required String unit,
    required String status,
    required IconData icon,
    required Color badgeColor,
  }) {
    return SphereFrostedCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppTheme.labelSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.labelSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SphereStatusPill(
                label: status,
                backgroundColor: AppTheme.pillDark,
                textColor: Colors.white,
              ),
              const Spacer(),
              SphereIconBadge(
                icon: icon,
                color: badgeColor,
                size: 40,
                iconSize: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hydrationControls(int current) {
    final pct = (current / 2500).clamp(0.0, 1.0);
    return SphereFrostedCard(
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SphereWhiteIconCircle(
                icon: Icons.local_drink_rounded,
                iconColor: AppTheme.pine,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hydration Tracker',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      '$current / 2500 ml today',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: AppTheme.labelSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _hydrationBtn(Icons.remove_rounded, () => _svc.updateHydration(-250)),
              const SizedBox(width: 8),
              _hydrationBtn(
                Icons.add_rounded,
                () => _svc.updateHydration(250),
                primary: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.45),
              valueColor: const AlwaysStoppedAnimation(AppTheme.pine),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hydrationBtn(IconData icon, VoidCallback onTap, {bool primary = false}) {
    return SphereTapScale(
      onTap: onTap,
      pressedScale: 0.9,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: primary ? AppTheme.pine : Colors.white.withValues(alpha: 0.8),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: primary ? Colors.white : AppTheme.pine,
        ),
      ),
    );
  }

  Widget _aiInsights(List<String> tips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 16, 2, 10),
          child: Row(
            children: [
              const Text(
                'SphereAI Insights',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              _genAI
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : SphereRoundIconButton(
                      tooltip: 'Refresh Insights',
                      icon: Icons.refresh_rounded,
                      size: 34,
                      iconSize: 16,
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        setState(() => _genAI = true);
                        await _svc.generateAISuggestions();
                        if (mounted) setState(() => _genAI = false);
                      },
                    ),
            ],
          ),
        ),
        if (tips.isEmpty)
          const SphereFrostedCard(
            radius: 22,
            child: Row(
              children: [
                SphereWhiteIconCircle(
                  icon: Icons.auto_awesome_rounded,
                  iconColor: AppTheme.pine,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tap refresh to generate personalized interventions.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...tips.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SphereFrostedCard(
                padding: const EdgeInsets.all(14),
                radius: 22,
                child: Row(
                  children: [
                    const SphereWhiteIconCircle(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: AppTheme.pine,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tip.toString(),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _dietSection(Map diet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Diet Planner', trailing: 'Daily meals'),
        _mealTile(
          'breakfast',
          'Breakfast',
          Icons.wb_sunny_outlined,
          AppTheme.badgeOrange,
          _asStringList(diet['breakfast']),
        ),
        _mealTile(
          'lunch',
          'Lunch',
          Icons.light_mode_outlined,
          AppTheme.badgeAmber,
          _asStringList(diet['lunch']),
        ),
        _mealTile(
          'dinner',
          'Dinner',
          Icons.nightlight_outlined,
          AppTheme.pine,
          _asStringList(diet['dinner']),
        ),
      ],
    );
  }

  Widget _mealTile(
    String key,
    String title,
    IconData icon,
    Color color,
    List items,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SphereFrostedCard(
        padding: EdgeInsets.zero,
        radius: 22,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            leading: SphereWhiteIconCircle(icon: icon, iconColor: color),
            title: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.ink,
              ),
            ),
            subtitle: Text(
              items.isEmpty ? 'No items logged' : '${items.length} items',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11.5,
                color: AppTheme.labelSecondary,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _dietCtrls[key],
                        decoration: const InputDecoration(
                          hintText: 'Add food item',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SphereRoundIconButton(
                      icon: Icons.add_rounded,
                      backgroundColor: AppTheme.pine,
                      iconColor: Colors.white,
                      size: 40,
                      iconSize: 19,
                      onTap: () {
                        final ctrl = _dietCtrls[key];
                        final val = ctrl?.text.trim();
                        if (ctrl == null || val == null || val.isEmpty) return;
                        _svc.addDietItem(key, val);
                        ctrl.clear();
                      },
                    ),
                  ],
                ),
              ),
              ...items.asMap().entries.map(
                    (e) => ListTile(
                      dense: true,
                      title: Text(
                        e.value.toString(),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: AppTheme.ink,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppTheme.danger,
                          size: 19,
                        ),
                        onPressed: () => _svc.removeDietItem(key, e.key),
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
