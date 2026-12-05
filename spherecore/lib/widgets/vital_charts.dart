import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../themes/app_theme.dart';
import 'sphere_ui.dart';

class VitalBarChartCard extends StatefulWidget {
  final int steps;
  final int hydration;
  final int hr;

  const VitalBarChartCard({
    super.key,
    required this.steps,
    required this.hydration,
    this.hr = 76,
  });

  @override
  State<VitalBarChartCard> createState() => _VitalBarChartCardState();
}

class _VitalBarChartCardState extends State<VitalBarChartCard> {
  int _tab = 0;
  int _selectedDay = 4;

  static const _days = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  static const _tabs = [
    (label: 'Steps', icon: Icons.directions_walk_rounded),
    (label: 'Vitals', icon: Icons.favorite_border_rounded),
    (label: 'Hydration', icon: Icons.bar_chart_rounded),
  ];

  List<double> _heights() {
    final seed = _tab == 0
        ? (widget.steps % 40)
        : (_tab == 1 ? widget.hr : (widget.hydration % 40));
    return List.generate(7, (i) {
      final base = 0.32 + ((math.sin(i * 1.2 + seed * 0.1 + _tab) + 1) * 0.25);
      return i == _selectedDay ? 0.92 : base.clamp(0.28, 0.72);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bars = _heights();
    final mainNum = switch (_tab) {
      0 => '${widget.steps}',
      1 => '${widget.hr}',
      _ => '${widget.hydration}',
    };
    final mainUnit = switch (_tab) {
      0 => 'average steps',
      1 => 'average bpm',
      _ => 'ml hydrated',
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: Colors.white.withValues(alpha: 0.1),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++) ...[
                    Expanded(
                      child: SphereTapScale(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _tab = i);
                        },
                        haptic: false,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _tab == i
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _tab == i
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.35),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _tabs[i].icon,
                                size: 13.5,
                                color:
                                    _tab == i ? AppTheme.pine : Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _tabs[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    fontWeight: _tab == i
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: _tab == i
                                        ? AppTheme.pine
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (i < _tabs.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFFE2E7F2).withValues(alpha: 0.88),
                      const Color(0xFFB9C4DA).withValues(alpha: 0.72),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                mainNum,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.ink,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  mainUnit,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w400,
                                    color: AppTheme.labelSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'This Week',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.ink,
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 14,
                                color: AppTheme.ink,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 120,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < _days.length; i++)
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3.5),
                                child: SphereTapScale(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedDay = i);
                                  },
                                  haptic: false,
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 260),
                                      curve: Curves.easeOutCubic,
                                      width: double.infinity,
                                      height: 112 * bars[i],
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(9),
                                        color: i == _selectedDay
                                            ? AppTheme.pine
                                            : Colors.white
                                                .withValues(alpha: 0.34),
                                        border: Border.all(
                                          color: i == _selectedDay
                                              ? AppTheme.pine
                                              : Colors.white
                                                  .withValues(alpha: 0.72),
                                          width: 1,
                                        ),
                                      ),
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 6),
                                          child: Text(
                                            _days[i],
                                            style: TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 9.5,
                                              fontWeight: i == _selectedDay
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: i == _selectedDay
                                                  ? Colors.white
                                                  : AppTheme.ink,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HeartRateMountainCard extends StatelessWidget {
  final int hr;

  const HeartRateMountainCard({super.key, required this.hr});

  @override
  Widget build(BuildContext context) {
    final base = (hr == 0 ? 78 : hr).toDouble();
    final values = [
      base - 14,
      base - 4,
      base - 11,
      base + 14,
      base - 9,
      base + 4,
      base - 12,
    ];

    return SphereFrostedCard(
      padding: EdgeInsets.zero,
      radius: 22,
      child: SizedBox(
        height: 204,
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(top: 38),
                child: CustomPaint(
                  painter: _MountainWavePainter(values: values),
                ),
              ),
            ),
            const Positioned(
              top: 12,
              left: 12,
              child: SphereWhiteIconCircle(
                icon: Icons.favorite_border_rounded,
                iconColor: AppTheme.pine,
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Heart rate',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.ink,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$hr',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Bpm',
                        style: TextStyle(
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
          ],
        ),
      ),
    );
  }
}

class _MountainWavePainter extends CustomPainter {
  final List<double> values;

  _MountainWavePainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final minV = values.reduce(math.min) - 6;
    final maxV = values.reduce(math.max) + 6;
    final range = (maxV - minV).clamp(1.0, double.infinity);

    var peakIdx = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[peakIdx]) peakIdx = i;
    }

    final pts = List.generate(values.length, (i) {
      final x = size.width * i / (values.length - 1);
      final norm = (values[i] - minV) / range;
      final y = 26 + (1 - norm) * (size.height * 0.45);
      return Offset(x, y);
    });

    final peak = pts[peakIdx];

    final dashPaint = Paint()
      ..color = AppTheme.pine.withValues(alpha: 0.4)
      ..strokeWidth = 1.2;
    for (var y = 6.0; y < peak.dy - 6; y += 5) {
      canvas.drawLine(Offset(peak.dx, y), Offset(peak.dx, y + 2.5), dashPaint);
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final cur = pts[i];
      final next = pts[i + 1];
      final midX = (cur.dx + next.dx) / 2;
      path.cubicTo(midX, cur.dy, midX, next.dy, next.dx, next.dy);
    }

    final area = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF303D67).withValues(alpha: 0.72),
            const Color(0xFF8C9AB8).withValues(alpha: 0.14),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawCircle(peak, 4.5, Paint()..color = AppTheme.pine);
    canvas.drawCircle(peak, 2.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _MountainWavePainter old) => old.values != values;
}

class VitalGaugeCard extends StatelessWidget {
  final int hr;
  final int spo2;
  final double temp;

  const VitalGaugeCard({
    super.key,
    required this.hr,
    required this.spo2,
    required this.temp,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: HeartRateMountainCard(hr: hr),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              _compactMetric(
                icon: Icons.air_rounded,
                iconColor: AppTheme.badgeOrange,
                label: 'SpO2',
                value: '$spo2',
                unit: '%',
              ),
              const SizedBox(height: 12),
              _compactMetric(
                icon: Icons.thermostat_rounded,
                iconColor: AppTheme.pine,
                label: 'Temperature',
                value: temp.toStringAsFixed(1),
                unit: '°C',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _compactMetric({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String unit,
  }) {
    return SphereFrostedCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: SizedBox(
        height: 68,
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SphereWhiteIconCircle(
              icon: icon,
              iconColor: iconColor,
              size: 30,
              iconSize: 16,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.labelSecondary,
                    height: 1.1,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      unit,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.labelSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MiniAreaSparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;

  const MiniAreaSparkline({
    super.key,
    required this.values,
    required this.color,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _MountainWavePainter(values: values),
      ),
    );
  }
}
