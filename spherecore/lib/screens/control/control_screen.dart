import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mjpeg_stream/mjpeg_stream.dart';
import 'package:http/http.dart' as http;
import '../../themes/app_theme.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/sphere_ui.dart';
import '../../utils/toast.dart';

enum ControlMode { auto, manual, hybrid }

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  WebSocketChannel? _channel;
  ControlMode _mode = ControlMode.hybrid;

  double _joyX = 0;
  double _joyY = 0;

  String _camIP = '';
  String _ctrlIP = '';
  final _camCtrl = TextEditingController();
  final _ctrlCtrl = TextEditingController();

  bool _connected = false;
  double _led = 0;
  Timer? _ledDebounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _camIP = p.getString('cam_ip') ?? '';
      _ctrlIP = p.getString('ctrl_ip') ?? '';
      _camCtrl.text = _camIP;
      _ctrlCtrl.text = _ctrlIP;
    });
    if (_ctrlIP.isNotEmpty) _connect();
  }

  void _connect() {
    final ip = _ctrlIP.isNotEmpty ? _ctrlIP : _camIP;
    if (ip.isEmpty) return;
    try {
      _channel?.sink.close();
      _channel = WebSocketChannel.connect(Uri.parse('ws://$ip:81'));
      setState(() => _connected = true);
      _send('M,${_mode.index}');
    } catch (_) {
      setState(() => _connected = false);
      showErrorToast('Connection failed: Check IP');
    }
  }

  void _send(String msg) {
    if (_channel != null && _connected) _channel!.sink.add(msg);
  }

  void _sendJoy(double x, double y) {
    _send('J,${(x * 25).toStringAsFixed(1)},${(y * 20).toStringAsFixed(1)}');
  }

  Future<void> _saveIPs() async {
    final p = await SharedPreferences.getInstance();
    final cam = _camCtrl.text.trim();
    final ctrl = _ctrlCtrl.text.trim();
    await p.setString('cam_ip', cam);
    await p.setString('ctrl_ip', ctrl);
    setState(() {
      _camIP = cam;
      _ctrlIP = ctrl;
    });
    _connect();
    showSuccessToast('Device IPs saved');
  }

  void _onLedChanged(double v) {
    setState(() => _led = v);
    _ledDebounce?.cancel();
    _ledDebounce = Timer(const Duration(milliseconds: 150), () async {
      final ip = _camIP.isNotEmpty ? _camIP : _ctrlIP;
      if (ip.isEmpty) return;
      try {
        await http.get(Uri.parse('http://$ip/led?val=${v.round()}'));
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _camCtrl.dispose();
    _ctrlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      bottomNavigationBar: const AppBottomNav(currentRoute: '/control'),
      body: SphereAmbientBackground(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SphereHeroHeader(
                eyebrow: 'HollowRover Link',
                title: 'Rover teleop\n& live vision',
                badgeLabel: _connected ? 'WS Connected' : 'Standby',
                badgeIcon:
                    _connected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                actions: [
                  SphereRoundIconButton(
                    tooltip: 'Reconnect',
                    icon: Icons.refresh_rounded,
                    onTap: _connect,
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
              sliver: SliverList.list(
                children: [
                  _streamSection(),
                  const SizedBox(height: 16),
                  _ledControl(),
                  const SizedBox(height: 18),
                  _modeSelector(),
                  const SizedBox(height: 20),
                  _joystickCard(),
                  const SizedBox(height: 20),
                  _configCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _streamSection() {
    final hasIp = _camIP.isNotEmpty || _ctrlIP.isNotEmpty;
    return Container(
      height: 232,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.lavenderTint,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppTheme.border, width: 1.2),
        boxShadow: AppTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasIp
          ? Stack(
              fit: StackFit.expand,
              children: [
                RotatedBox(
                  quarterTurns: 2,
                  child: MJPEGStreamScreen(
                    streamUrl:
                        'http://${_camIP.isNotEmpty ? _camIP : _ctrlIP}/streamahh',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 232,
                    showLiveIcon: true,
                    timeout: const Duration(seconds: 5),
                  ),
                ),
                const Positioned(
                  top: 14,
                  left: 14,
                  child: SphereStatusPill(
                    label: 'LIVE FEED',
                    backgroundColor: AppTheme.primary,
                    textColor: Colors.white,
                    dotColor: AppTheme.danger,
                  ),
                ),
              ],
            )
          : const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SphereIconBadge(
                    icon: Icons.videocam_off_rounded,
                    color: AppTheme.secondary,
                    size: 56,
                    iconSize: 26,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Enter ESP32-CAM IP below to stream',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppTheme.labelSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _ledControl() {
    final pct = ((_led / 255) * 100).round();
    return SphereFrostedCard(
      color: AppTheme.sageTint,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              SphereIconBadge(
                icon: _led > 0
                    ? Icons.lightbulb_rounded
                    : Icons.lightbulb_outline_rounded,
                color: _led > 0 ? AppTheme.amber : AppTheme.muted,
                size: 40,
                iconSize: 19,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'LED Fill Light',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SphereStatusPill(
                label: '$pct%',
                backgroundColor: AppTheme.primary,
                textColor: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Slider(
            value: _led,
            min: 0,
            max: 255,
            onChanged: _onLedChanged,
          ),
        ],
      ),
    );
  }

  Widget _modeSelector() {
    return SphereFrostedCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Operation Mode',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: ControlMode.values.map((m) {
                final sel = _mode == m;
                return Expanded(
                  child: SphereTapScale(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _mode = m);
                      _send('M,${m.index}');
                    },
                    haptic: false,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: sel ? AppTheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        m.name.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: sel ? Colors.white : AppTheme.labelSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _joystickCard() {
    return SphereFrostedCard(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
      radius: 30,
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Drive Joystick',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: AppTheme.ink,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              SphereStatusPill(
                label: 'X ${(_joyX * 100).round()}  Y ${(_joyY * 100).round()}',
                backgroundColor: AppTheme.sageTint,
                textColor: AppTheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onPanUpdate: (d) {
              setState(() {
                _joyX = (_joyX + d.delta.dx / 100).clamp(-1, 1);
                _joyY = (_joyY + d.delta.dy / 100).clamp(-1, 1);
              });
              _sendJoy(_joyX, _joyY);
            },
            onPanEnd: (_) {
              HapticFeedback.lightImpact();
              setState(() {
                _joyX = 0;
                _joyY = 0;
              });
              _send('J,0,0');
            },
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.background,
                border: Border.all(
                  color: AppTheme.border,
                  width: 1.5,
                ),
              ),
              child: CustomPaint(
                painter: _JoystickPainter(
                  x: _joyX,
                  y: _joyY,
                  knobColor: AppTheme.primary,
                  baseColor: AppTheme.primary.withValues(alpha: 0.16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _configCard() {
    return SphereFrostedCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              SphereIconBadge(
                icon: Icons.router_rounded,
                color: AppTheme.primary,
                size: 40,
                iconSize: 19,
              ),
              SizedBox(width: 12),
              Text(
                'Device Configuration',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _camCtrl,
            decoration: const InputDecoration(
              labelText: 'ESP32-CAM IP',
              hintText: '192.168.1.10',
              prefixIcon: Icon(Icons.videocam_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrlCtrl,
            decoration: const InputDecoration(
              labelText: 'Servo ESP32 IP',
              hintText: '192.168.1.11',
              prefixIcon: Icon(Icons.memory_rounded),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveIPs,
              icon: const Icon(Icons.link_rounded, size: 20),
              label: const Text('Apply & Connect'),
            ),
          ),
        ],
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  final double x;
  final double y;
  final Color knobColor;
  final Color baseColor;

  _JoystickPainter({
    required this.x,
    required this.y,
    required this.knobColor,
    required this.baseColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    final ring = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(c, r * 0.38, ring);
    canvas.drawCircle(c, r * 0.68, ring);

    canvas.drawLine(Offset(c.dx - 12, c.dy), Offset(c.dx + 12, c.dy), ring);
    canvas.drawLine(Offset(c.dx, c.dy - 12), Offset(c.dx, c.dy + 12), ring);

    final knob = Offset(c.dx + x * r * 0.65, c.dy + y * r * 0.65);

    canvas.drawCircle(
      knob,
      30,
      Paint()
        ..color = AppTheme.secondary.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    canvas.drawCircle(
      knob,
      25,
      Paint()
        ..shader = RadialGradient(
          colors: [AppTheme.secondary, knobColor],
        ).createShader(Rect.fromCircle(center: knob, radius: 25)),
    );

    canvas.drawCircle(
      knob - const Offset(6, 6),
      6,
      Paint()..color = Colors.white.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(covariant _JoystickPainter old) =>
      old.x != x || old.y != y || old.knobColor != knobColor;
}
