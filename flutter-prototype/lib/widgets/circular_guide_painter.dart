import 'dart:math';
import 'package:flutter/material.dart';

/// CustomPainter que dibuja:
///  - Elipse de silueta humana (guía de posicionamiento)
///  - Arco de progreso de 360° con gradiente
///  - Marcas de cuadrante
///  - Overlay oscuro fuera del óvalo
///  - Ícono de rotación animado
class CircularGuidePainter extends CustomPainter {
  final double progress;   // 0.0 → 1.0
  final bool isRecording;
  final double pulseValue; // 0.0 → 1.0 (animación de pulso)

  CircularGuidePainter({
    required this.progress,
    required this.isRecording,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width  / 2;
    final cy = size.height / 2;

    // ── Parámetros del óvalo guía ──────────────────────────────────
    final ovalRx = size.width  * 0.36;   // radio horizontal
    final ovalRy = size.height * 0.30;   // radio vertical
    final ovalRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width:  ovalRx * 2,
      height: ovalRy * 2,
    );

    // ── 1. Overlay oscuro (fuera del óvalo) ──────────────────────────
    final overlayPaint = Paint()..color = Colors.black.withOpacity(0.55);
    final fullRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final clipPath = Path()
      ..addRect(fullRect)
      ..addOval(ovalRect);
    canvas.drawPath(clipPath, overlayPaint..blendMode = BlendMode.srcOver);

    // Volvemos al modo normal
    canvas.saveLayer(fullRect, Paint());

    // ── 2. Relleno oscuro con agujero (efecto viñeta) ───────────────
    final vignettePaint = Paint()
      ..blendMode = BlendMode.dstOut
      ..shader = RadialGradient(
        radius: 0.7,
        colors: [Colors.transparent, Colors.black.withOpacity(0.3)],
      ).createShader(ovalRect);
    canvas.drawOval(ovalRect, vignettePaint);
    canvas.restore();

    // ── 3. Borde del óvalo (guía base) ────────────────────────────
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = isRecording
          ? Colors.white.withOpacity(0.25)
          : Colors.white.withOpacity(0.40)
      ..strokeWidth = 1.5;
    canvas.drawOval(ovalRect, borderPaint);

    // ── 4. Arco de progreso (360°) ─────────────────────────────────
    if (isRecording && progress > 0) {
      // Radio de arco ligeramente mayor al óvalo para que rodee la guía
      final arcRadius = ovalRx * 1.08;
      final arcRect   = Rect.fromCenter(
        center: Offset(cx, cy),
        width:  arcRadius * 2,
        height: arcRadius * 2,
      );

      // Gradiente cónico (simulado con sweep gradient)
      final sweepPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth  = 5
        ..strokeCap    = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -pi / 2,
          endAngle:    -pi / 2 + 2 * pi * progress,
          colors: const [
            Color(0xFF6C63FF),
            Color(0xFF9C95FF),
            Color(0xFF00E5CC),
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(arcRect);

      canvas.drawArc(
        arcRect,
        -pi / 2,           // inicio: arriba
        2 * pi * progress, // barrido
        false,
        sweepPaint,
      );

      // Punta brillante del arco
      final tipAngle = -pi / 2 + 2 * pi * progress;
      final tipX = cx + arcRadius * cos(tipAngle);
      final tipY = cy + arcRadius * sin(tipAngle);
      canvas.drawCircle(
        Offset(tipX, tipY),
        7,
        Paint()
          ..color  = const Color(0xFF00E5CC)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawCircle(
        Offset(tipX, tipY),
        4,
        Paint()..color = Colors.white,
      );
    }

    // ── 5. Marcas de cuadrante (0°, 90°, 180°, 270°) ──────────────
    final tickPaint = Paint()
      ..color = Colors.white.withOpacity(isRecording ? 0.3 : 0.5)
      ..strokeWidth = 1.5;
    const tickCount = 12; // una marca cada 30°
    final tickRadius = ovalRx * 1.08;
    for (var i = 0; i < tickCount; i++) {
      final angle = (2 * pi / tickCount) * i - pi / 2;
      final isMain = i % 3 == 0;
      final inner = tickRadius - (isMain ? 12 : 6);
      final outer = tickRadius + 2;
      canvas.drawLine(
        Offset(cx + inner * cos(angle), cy + inner * sin(angle)),
        Offset(cx + outer * cos(angle), cy + outer * sin(angle)),
        tickPaint..strokeWidth = isMain ? 2.0 : 1.0,
      );
    }

    // ── 6. Ícono de rotación central (solo antes de grabar) ────────
    if (!isRecording) {
      _drawRotationIcon(canvas, Offset(cx, cy), pulseValue);
    }

    // ── 7. Texto de porcentaje (durante grabación) ─────────────────
    if (isRecording) {
      final pct = (progress * 100).toInt();
      final textPainter = TextPainter(
        text: TextSpan(
          text: '$pct%',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(cx - textPainter.width / 2,
               cy + ovalRy + 24),
      );
    }

    // ── 8. Pulso de borde del óvalo ────────────────────────────────
    if (!isRecording) {
      final pulsePaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFF6C63FF).withOpacity(0.15 + pulseValue * 0.20)
        ..strokeWidth = 2 + pulseValue * 4;
      final pulseScale = 1.02 + pulseValue * 0.025;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width:  ovalRx * 2 * pulseScale,
          height: ovalRy * 2 * pulseScale,
        ),
        pulsePaint,
      );
    }
  }

  /// Dibuja un ícono de flechas circulares indicando rotación
  void _drawRotationIcon(Canvas canvas, Offset center, double pulse) {
    final radius = 32.0 + pulse * 4;
    final arrowPaint = Paint()
      ..color = Colors.white.withOpacity(0.55 + pulse * 0.2)
      ..style  = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap   = StrokeCap.round;

    // Arco superior (izquierda a derecha)
    canvas.drawArc(
      Rect.fromCenter(center: center, width: radius * 2, height: radius * 2),
      pi * 1.1,
      pi * 0.8,
      false,
      arrowPaint,
    );

    // Cabeza de flecha derecha superior
    final tipRight = Offset(
      center.dx + radius * cos(pi * 1.9),
      center.dy + radius * sin(pi * 1.9),
    );
    _drawArrowHead(canvas, tipRight, -0.3, arrowPaint);

    // Arco inferior (derecha a izquierda)
    canvas.drawArc(
      Rect.fromCenter(center: center, width: radius * 2, height: radius * 2),
      pi * 0.1,
      pi * 0.8,
      false,
      arrowPaint,
    );

    // Cabeza de flecha izquierda inferior
    final tipLeft = Offset(
      center.dx + radius * cos(pi * 0.1),
      center.dy + radius * sin(pi * 0.1),
    );
    _drawArrowHead(canvas, tipLeft, pi - 0.3, arrowPaint);
  }

  void _drawArrowHead(Canvas canvas, Offset tip, double angle, Paint paint) {
    const len = 10.0;
    const spread = 0.5;
    final p1 = Offset(
      tip.dx + len * cos(angle + spread),
      tip.dy + len * sin(angle + spread),
    );
    final p2 = Offset(
      tip.dx + len * cos(angle - spread),
      tip.dy + len * sin(angle - spread),
    );
    canvas.drawLine(tip, p1, paint);
    canvas.drawLine(tip, p2, paint);
  }

  @override
  bool shouldRepaint(CircularGuidePainter old) =>
      old.progress    != progress    ||
      old.isRecording != isRecording ||
      old.pulseValue  != pulseValue;
}
