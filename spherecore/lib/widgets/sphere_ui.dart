import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../themes/app_theme.dart';

class SphereAmbientBackground extends StatelessWidget {
  final Widget child;
  final bool lightCanvas;

  const SphereAmbientBackground({
    super.key,
    required this.child,
    this.lightCanvas = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = lightCanvas
        ? Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFECEFF7),
                      Color(0xFFF5F6FA),
                      Color(0xFFF9F8F6),
                    ],
                  ),
                ),
              ),
              child,
            ],
          )
        : Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: [0.0, 0.38, 0.72, 1.0],
                    colors: [
                      Color(0xFF7080A3),
                      Color(0xFF394973),
                      Color(0xFF212C4D),
                      Color(0xFF4A6282),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: -60,
                right: -50,
                child: _SoftMist(
                  size: 260,
                  color: const Color(0xFFB4C0D8).withValues(alpha: 0.44),
                ),
              ),
              Positioned(
                top: 220,
                left: -70,
                child: _SoftMist(
                  size: 240,
                  color: const Color(0xFF17203B).withValues(alpha: 0.52),
                ),
              ),
              Positioned(
                bottom: -40,
                right: -40,
                child: _SoftMist(
                  size: 280,
                  color: const Color(0xFF5C4E4E).withValues(alpha: 0.32),
                ),
              ),
              child,
            ],
          );

    return _SphereRouteSwipeLayer(child: bg);
  }
}

class _SphereRouteSwipeLayer extends StatefulWidget {
  final Widget child;

  const _SphereRouteSwipeLayer({required this.child});

  @override
  State<_SphereRouteSwipeLayer> createState() => _SphereRouteSwipeLayerState();
}

class _SphereRouteSwipeLayerState extends State<_SphereRouteSwipeLayer> {
  static const _routes = [
    '/dashboard',
    '/vital32',
    '/control',
    '/reminders',
    '/members',
    '/profile',
  ];

  double _dragDx = 0;

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.of(context)?.settings.name;
    final idx = current == null ? -1 : _routes.indexOf(current);
    if (idx < 0) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dragDx = 0,
      onHorizontalDragUpdate: (details) {
        final next = _dragDx + details.delta.dx;
        final canGoRight = idx < _routes.length - 1;
        final canGoLeft = idx > 0;
        if ((next < 0 && !canGoRight) || (next > 0 && !canGoLeft)) {
          setState(() => _dragDx = next * 0.25);
        } else {
          setState(() => _dragDx = next);
        }
      },
      onHorizontalDragCancel: () => setState(() => _dragDx = 0),
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        final swipeLeft = velocity < -380 || _dragDx < -75;
        final swipeRight = velocity > 380 || _dragDx > 75;
        setState(() => _dragDx = 0);
        if (swipeLeft && idx < _routes.length - 1) {
          HapticFeedback.selectionClick();
          Navigator.pushReplacementNamed(
            context,
            _routes[idx + 1],
            arguments: 1,
          );
        } else if (swipeRight && idx > 0) {
          HapticFeedback.selectionClick();
          Navigator.pushReplacementNamed(
            context,
            _routes[idx - 1],
            arguments: -1,
          );
        }
      },
      child: AnimatedSlide(
        offset: Offset((_dragDx * 0.00055).clamp(-0.045, 0.045), 0),
        duration: _dragDx == 0
            ? const Duration(milliseconds: 220)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _SoftMist extends StatelessWidget {
  final double size;
  final Color color;

  const _SoftMist({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 65, sigmaY: 65),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}

class SphereTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool haptic;

  const SphereTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.haptic = true,
  });

  @override
  State<SphereTapScale> createState() => _SphereTapScaleState();
}

class _SphereTapScaleState extends State<SphereTapScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class SphereIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final Color? iconColor;

  const SphereIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.iconSize = 20,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
        border: Border.all(
          color: color.withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: iconColor ?? Colors.white,
        ),
      ),
    );
  }
}

class SphereWhiteIconCircle extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final double size;
  final double iconSize;

  const SphereWhiteIconCircle({
    super.key,
    required this.icon,
    this.iconColor = AppTheme.pine,
    this.size = 34,
    this.iconSize = 17,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

class SphereRoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;
  final String? tooltip;

  const SphereRoundIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.backgroundColor,
    this.iconColor,
    this.size = 40,
    this.iconSize = 18,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final btn = SphereTapScale(
      onTap: onTap,
      pressedScale: 0.9,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: backgroundColor ?? Colors.white.withValues(alpha: 0.14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.34),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: iconColor ?? Colors.white,
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return btn;
    return Tooltip(message: tooltip!, child: btn);
  }
}

class SphereStatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;
  final Color? dotColor;

  const SphereStatusPill({
    super.key,
    required this.label,
    this.backgroundColor = AppTheme.pillDark,
    this.textColor = Colors.white,
    this.icon,
    this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 5.5,
              height: 5.5,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: textColor,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class SphereFrostedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double radius;
  final Border? border;

  const SphereFrostedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.onLongPress,
    this.radius = 22,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final topColor = color ?? AppTheme.glassFillTop;
    final bottomColor = color ?? AppTheme.glassFillBottom;

    final box = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                topColor.withValues(alpha: 0.78),
                bottomColor.withValues(alpha: 0.62),
              ],
            ),
            border: border ??
                Border.all(
                  color: Colors.white.withValues(alpha: 0.48),
                  width: 1,
                ),
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return box;
    return SphereTapScale(onTap: onTap, onLongPress: onLongPress, child: box);
  }
}

class SphereDarkProgressCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final String valueLabel;
  final double progress;
  final Color ringColor;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SphereDarkProgressCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.valueLabel,
    required this.progress,
    this.ringColor = AppTheme.badgeOrange,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    return SphereFrostedCard(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SphereIconBadge(
            icon: icon,
            color: AppTheme.badgeOrange,
            size: 42,
            iconSize: 19,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppTheme.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppTheme.labelSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: AppTheme.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
              Text(
                valueLabel,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: AppTheme.labelSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          trailing ??
              SizedBox(
                width: 40,
                height: 40,
                child: CustomPaint(
                  painter: _MiniRingPainter(
                    progress: progress.clamp(0.0, 1.0),
                    color: AppTheme.pine,
                  ),
                  child: Center(
                    child: Text(
                      '$pct%',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: AppTheme.pine,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _MiniRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _MiniRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 3;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppTheme.pine.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniRingPainter old) =>
      old.progress != progress || old.color != color;
}

class SphereHeroHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String badgeLabel;
  final IconData badgeIcon;
  final List<Widget> actions;
  final Widget? bottomChild;

  const SphereHeroHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.badgeLabel,
    this.badgeIcon = Icons.auto_awesome_rounded,
    this.actions = const [],
    this.bottomChild,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPad + 12, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Image.asset('assets/images/logo_main.png'),
              ),
              const Spacer(),
              ...actions.expand((w) => [const SizedBox(width: 8), w]),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 21,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.3,
              height: 1.28,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$eyebrow  •  $badgeLabel',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.76),
            ),
          ),
          if (bottomChild != null) ...[
            const SizedBox(height: 16),
            bottomChild!,
          ],
        ],
      ),
    );
  }
}
