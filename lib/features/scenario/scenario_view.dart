import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/store/progress_store.dart';

/// Original animated road scenario. The scene is plain data (road kind,
/// signs, actors with paths), drawn with a CustomPainter. Coordinates are
/// 0..100 on both axes; the view is square.
class ScenarioView extends StatefulWidget {
  const ScenarioView({
    super.key,
    required this.scene,
    this.autoplay = true,
    this.initialT = 0,
  });

  final Map<String, dynamic> scene;
  final bool autoplay;
  final double initialT;

  @override
  State<ScenarioView> createState() => _ScenarioViewState();
}

class _ScenarioViewState extends State<ScenarioView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
    value: widget.initialT,
  );
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoplay) _play();
  }

  void _play() {
    _playing = true;
    _c.repeat();
  }

  void _toggle() {
    setState(() {
      if (_playing) {
        _c.stop();
        _playing = false;
      } else {
        _play();
      }
    });
  }

  void _replay() {
    _c.value = 0;
    setState(_play);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(
                  key: const Key('scenario_canvas'),
                  painter: ScenePainter(widget.scene, _c.value),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: AppScope.sOf(context).t('tekrar_oynat'),
              onPressed: _replay,
              icon: const Icon(Icons.replay_rounded),
            ),
            IconButton.filledTonal(
              key: const Key('scenario_toggle'),
              tooltip: _playing ? 'Duraklat' : 'Oynat',
              onPressed: _toggle,
              icon: Icon(
                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            Icon(
              Icons.directions_car_filled_rounded,
              size: 18,
              color: scheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              AppScope.sOf(context).t('mavi_arac_sensin'),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ],
    );
  }
}

class ScenePainter extends CustomPainter {
  ScenePainter(this.scene, this.t);
  final Map<String, dynamic> scene;
  final double t;

  static const _asphalt = Color(0xFF4A4F57);
  static const _grass = Color(0xFF7FB069);
  static const _walk = Color(0xFFC9C6BE);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final sy = size.height / 100;
    canvas.save();
    canvas.scale(s, sy);
    // Uniform unit sizes are drawn in a square-ish space; sy/s ~ 1/1.2.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 100, 100),
      Paint()..color = _grass,
    );
    _road(canvas, scene['road'] as String? ?? 'cross');
    for (final sg in (scene['signs'] as List? ?? const [])) {
      _sign(canvas, sg as Map<String, dynamic>);
    }
    for (final a in (scene['actors'] as List? ?? const [])) {
      _actor(canvas, a as Map<String, dynamic>, s / sy);
    }
    if (scene['rain'] == true) _rain(canvas);
    canvas.restore();
  }

  void _rect(Canvas c, double x0, double y0, double x1, double y1, Color col) =>
      c.drawRect(Rect.fromLTRB(x0, y0, x1, y1), Paint()..color = col);

  void _dashedV(
    Canvas c,
    double x,
    double y0,
    double y1, {
    Color col = Colors.white,
  }) {
    final p = Paint()..color = col;
    for (var y = y0; y < y1; y += 8) {
      c.drawRect(Rect.fromLTWH(x - 0.5, y, 1, 4.5), p);
    }
  }

  void _dashedH(Canvas c, double y, double x0, double x1) {
    final p = Paint()..color = Colors.white;
    for (var x = x0; x < x1; x += 8) {
      c.drawRect(Rect.fromLTWH(x, y - 0.5, 4.5, 1), p);
    }
  }

  void _road(Canvas c, String kind) {
    switch (kind) {
      case 'cross':
        _rect(c, 36, 0, 64, 100, _asphalt);
        _rect(c, 0, 36, 100, 64, _asphalt);
        _dashedV(c, 50, 0, 34);
        _dashedV(c, 50, 66, 100);
        _dashedH(c, 50, 0, 34);
        _dashedH(c, 50, 66, 100);
        for (var i = 0; i < 6; i++) {
          _rect(c, 52 + i * 2, 66.5, 53.2 + i * 2, 69.5, Colors.white70);
        }
      case 'twoway':
      case 'crest':
        _rect(c, 30, 0, 70, 100, _asphalt);
        _rect(c, 28.5, 0, 30, 100, Colors.white);
        _rect(c, 70, 0, 71.5, 100, Colors.white);
        final line = scene['line'] as String? ?? 'dashed';
        if (line == 'solid') {
          _rect(c, 49.3, 0, 50.7, 100, Colors.white);
        } else {
          _dashedV(c, 50, 0, 100);
        }
        if (kind == 'crest') {
          final p = Paint()..color = const Color(0xFFB9D98A);
          final path = Path()
            ..moveTo(0, 36)
            ..quadraticBezierTo(50, 8, 100, 36)
            ..lineTo(100, 0)
            ..lineTo(0, 0)
            ..close();
          c.drawPath(path, p);
        }
      case 'oneway':
        _rect(c, 30, 0, 70, 100, _asphalt);
        _rect(c, 28.5, 0, 30, 100, Colors.white);
        _rect(c, 70, 0, 71.5, 100, Colors.white);
        _dashedV(c, 50, 0, 100);
      case 'merge':
        _rect(c, 28, 0, 64, 100, _asphalt);
        _rect(c, 26.5, 0, 28, 100, Colors.white);
        _dashedV(c, 46, 0, 100);
        final ramp = Path()
          ..moveTo(64, 30)
          ..lineTo(64, 100)
          ..lineTo(80, 100)
          ..lineTo(80, 70)
          ..close();
        c.drawPath(ramp, Paint()..color = _asphalt);
        _rect(c, 63.5, 30, 65, 100, Colors.white54);
      case 'exit':
        _rect(c, 28, 0, 64, 100, _asphalt);
        _rect(c, 26.5, 0, 28, 100, Colors.white);
        _dashedV(c, 46, 0, 100);
        final ramp = Path()
          ..moveTo(64, 70)
          ..lineTo(64, 30)
          ..lineTo(80, 0)
          ..lineTo(80, 0)
          ..lineTo(80, 36)
          ..close();
        c.drawPath(ramp, Paint()..color = _asphalt);
        _rect(c, 63.5, 30, 65, 70, Colors.white54);
    }
    if (scene['zebra'] == true) {
      for (var i = 0; i < 8; i++) {
        _rect(c, 31 + i * 5, 40, 34.2 + i * 5, 52, Colors.white);
      }
      _rect(c, 0, 38, 30, 54, _walk);
      _rect(c, 70, 38, 100, 54, _walk);
    }
  }

  void _sign(Canvas c, Map<String, dynamic> sg) {
    final pos = Offset(
      (sg['x'] as num).toDouble(),
      (sg['y'] as num).toDouble(),
    );
    final kind = sg['kind'] as String;
    final red = Paint()..color = const Color(0xFFD62828);
    c.drawRect(
      Rect.fromCenter(center: pos.translate(0, 5), width: 0.9, height: 9),
      Paint()..color = Colors.grey.shade600,
    );
    switch (kind) {
      case 'stop':
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final a = math.pi / 8 + i * math.pi / 4;
          final p = pos + Offset(math.cos(a), math.sin(a)) * 5;
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        c.drawPath(path, red);
        c.drawRect(
          Rect.fromCenter(center: pos, width: 7, height: 1.6),
          Paint()..color = Colors.white,
        );
      case 'yield':
        final path = Path()
          ..moveTo(pos.dx - 5.5, pos.dy - 3.5)
          ..lineTo(pos.dx + 5.5, pos.dy - 3.5)
          ..lineTo(pos.dx, pos.dy + 5.5)
          ..close();
        c.drawPath(path, red);
        final inner = Path()
          ..moveTo(pos.dx - 3, pos.dy - 2)
          ..lineTo(pos.dx + 3, pos.dy - 2)
          ..lineTo(pos.dx, pos.dy + 3)
          ..close();
        c.drawPath(inner, Paint()..color = Colors.white);
      case 'school':
        final path = Path()
          ..moveTo(pos.dx, pos.dy - 5.5)
          ..lineTo(pos.dx + 5.5, pos.dy + 4)
          ..lineTo(pos.dx - 5.5, pos.dy + 4)
          ..close();
        c.drawPath(path, red);
        final inner = Path()
          ..moveTo(pos.dx, pos.dy - 3)
          ..lineTo(pos.dx + 3.3, pos.dy + 2.6)
          ..lineTo(pos.dx - 3.3, pos.dy + 2.6)
          ..close();
        c.drawPath(inner, Paint()..color = const Color(0xFFFFD60A));
        c.drawCircle(
          pos.translate(-0.9, 0),
          0.7,
          Paint()..color = Colors.black,
        );
        c.drawCircle(
          pos.translate(0.9, 0.3),
          0.7,
          Paint()..color = Colors.black,
        );
    }
  }

  void _rain(Canvas c) {
    final p = Paint()
      ..color = Colors.white70
      ..strokeWidth = 0.35;
    final off = (t * 40) % 10;
    for (var i = 0; i < 18; i++) {
      for (var j = 0; j < 12; j++) {
        final x = i * 6.0 + (j.isEven ? 2 : 0);
        final y = j * 9.0 + off;
        c.drawLine(Offset(x, y), Offset(x - 0.8, y + 2.6), p);
      }
    }
  }

  // Position and heading along the actor's polyline for the current t.
  (Offset, double) _pose(List pts, double t0, double t1) {
    final P = [
      for (final p in pts)
        Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ];
    var u = t1 <= t0 ? 1.0 : ((t - t0) / (t1 - t0)).clamp(0.0, 1.0);
    u = u * u * (3 - 2 * u);
    final lens = <double>[];
    var total = 0.0;
    for (var i = 0; i < P.length - 1; i++) {
      final l = (P[i + 1] - P[i]).distance;
      lens.add(l);
      total += l;
    }
    var d = u * total;
    for (var i = 0; i < lens.length; i++) {
      if (d <= lens[i] || i == lens.length - 1) {
        final f = lens[i] == 0 ? 0.0 : (d / lens[i]).clamp(0.0, 1.0);
        final pos = Offset.lerp(P[i], P[i + 1], f)!;
        final dir = P[i + 1] - P[i];
        return (pos, math.atan2(dir.dx, -dir.dy));
      }
      d -= lens[i];
    }
    return (P.first, 0);
  }

  void _actor(Canvas c, Map<String, dynamic> a, double aspect) {
    final win = (a['t'] as List?) ?? const [0, 1];
    final (pos, ang) = _pose(
      a['p'] as List,
      (win[0] as num).toDouble(),
      (win[1] as num).toDouble(),
    );
    final kind = a['k'] as String? ?? 'car';
    c.save();
    c.translate(pos.dx, pos.dy);
    if (kind == 'ped') {
      c.scale(1, aspect);
      final moving =
          (a['p'] as List).length > 1 &&
          t > ((win[0] as num).toDouble()) &&
          t < ((win[1] as num).toDouble());
      final step = moving ? math.sin(t * 60) * 0.4 : 0.0;
      c.drawOval(
        Rect.fromCenter(center: Offset(step, 0), width: 6.4, height: 3.6),
        Paint()..color = Color(a['c'] as int? ?? 0xFFF4A261),
      );
      c.drawOval(
        Rect.fromCenter(center: Offset(step, 0), width: 6.4, height: 3.6),
        Paint()
          ..color = Colors.black38
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.4,
      );
      c.drawCircle(
        Offset(step, 0),
        1.7,
        Paint()..color = const Color(0xFF3A2E2A),
      );
      c.restore();
      return;
    }
    c.rotate(ang);
    c.scale(1, aspect);
    final w = kind == 'truck' ? 9.0 : 7.0;
    final h = kind == 'truck' ? 20.0 : 13.0;
    final col = Color(a['c'] as int? ?? 0xFFE76F51);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      const Radius.circular(1.8),
    );
    c.drawRRect(
      body.shift(const Offset(0.4, 0.6)),
      Paint()..color = Colors.black26,
    );
    c.drawRRect(body, Paint()..color = col);
    if (kind == 'truck') {
      c.drawRect(
        Rect.fromLTWH(-w / 2 + 0.6, -h / 2 + 5.5, w - 1.2, h - 6.5),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      c.drawRect(
        Rect.fromLTWH(-w / 2 + 0.8, -h / 2 + 0.8, w - 1.6, 3.2),
        Paint()..color = const Color(0xFF9AD1FF),
      );
    } else {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-w / 2 + 0.9, -h / 2 + 2.6, w - 1.8, 3.4),
          const Radius.circular(0.8),
        ),
        Paint()..color = const Color(0xFF9AD1FF),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-w / 2 + 0.9, h / 2 - 4.4, w - 1.8, 2.2),
          const Radius.circular(0.8),
        ),
        Paint()..color = const Color(0xFF7BB3E0),
      );
    }
    if (kind == 'ambulance') {
      final on = (t * 16).floor().isEven;
      c.drawRect(
        Rect.fromLTWH(-0.5, -1.5, 1, 3),
        Paint()..color = const Color(0xFFD62828),
      );
      c.drawRect(
        Rect.fromLTWH(-1.5, -0.5, 3, 1),
        Paint()..color = const Color(0xFFD62828),
      );
      c.drawCircle(
        Offset(-2, -h / 2 + 4),
        1.1,
        Paint()..color = on ? const Color(0xFFFF3B30) : const Color(0xFF3A86FF),
      );
      c.drawCircle(
        Offset(2, -h / 2 + 4),
        1.1,
        Paint()..color = on ? const Color(0xFF3A86FF) : const Color(0xFFFF3B30),
      );
    }
    // Brake lights.
    final br = a['brake'] as List?;
    if (br != null && t >= (br[0] as num) && t <= (br[1] as num)) {
      final p = Paint()..color = const Color(0xFFFF1E1E);
      c.drawRect(Rect.fromLTWH(-w / 2 + 0.3, h / 2 - 1.3, 1.8, 1.1), p);
      c.drawRect(Rect.fromLTWH(w / 2 - 2.1, h / 2 - 1.3, 1.8, 1.1), p);
    }
    // Turn signal (blinking).
    final sig = a['sig'] as String?;
    if (sig != null && (t * 10).floor().isEven) {
      final p = Paint()..color = const Color(0xFFFFB703);
      final x = sig == 'L' ? -w / 2 - 0.6 : w / 2 + 0.6;
      c.drawCircle(Offset(x, -h / 2 + 0.8), 0.9, p);
      c.drawCircle(Offset(x, h / 2 - 0.8), 0.9, p);
    }
    if (a['you'] == true) {
      c.drawCircle(
        Offset.zero,
        h * 0.62,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(ScenePainter old) => old.t != t || old.scene != scene;
}
