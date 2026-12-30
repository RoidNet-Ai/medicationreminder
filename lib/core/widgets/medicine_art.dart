import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

const medicineColors = <Color>[
  Color(0xFF147A66),
  Color(0xFF2563EB),
  Color(0xFFD97706),
  Color(0xFFDB2777),
  Color(0xFF7C3AED),
  Color(0xFF0891B2),
  Color(0xFFDC2626),
  Color(0xFF65A30D),
];

Color medicineColor(int index) =>
    medicineColors[index.abs() % medicineColors.length];

/// Programmatic capsule + clock artwork, always clipped inside its frame.
class MedicineArt extends StatelessWidget {
  const MedicineArt({super.key, this.colorIndex = 0, this.height = 150});
  final int colorIndex;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _MedicinePainter(medicineColor(colorIndex)),
        ),
      ),
    );
  }
}

class _MedicinePainter extends CustomPainter {
  _MedicinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [color.withValues(alpha: 0.92), const Color(0xFF0F3D35)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(rect));
    final bubble = Paint()..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.08),
        size.height * 0.55, bubble);
    canvas.drawCircle(Offset(size.width * 0.05, size.height * 1.02),
        size.height * 0.48, bubble);

    canvas.save();
    canvas.translate(size.width * 0.50, size.height * 0.52);
    canvas.rotate(-0.62);
    final capsule = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.58,
          height: size.height * 0.42),
      Radius.circular(size.height * 0.21),
    );
    canvas.drawRRect(capsule, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipRRect(capsule);
    canvas.drawRect(
      Rect.fromLTWH(0, -size.height * 0.25, size.width * 0.32, size.height * 0.5),
      Paint()..color = const Color(0xFFF06449),
    );
    canvas.restore();
    canvas.restore();

    final center = Offset(size.width * 0.50, size.height * 0.52);
    final radius = size.height * 0.27;
    canvas.drawCircle(center, radius + 7, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0F3D35));
    canvas.drawCircle(center, radius * 0.78, Paint()..color = Colors.white);
    final hand = Paint()
      ..color = const Color(0xFF0F3D35)
      ..strokeWidth = math.max(4, radius * 0.12)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, center + Offset(0, -radius * 0.48), hand);
    canvas.drawLine(
        center, center + Offset(radius * 0.38, radius * 0.24), hand);
    canvas.drawCircle(center, radius * 0.11,
        Paint()..color = const Color(0xFFF06449));
  }

  @override
  bool shouldRepaint(covariant _MedicinePainter old) => old.color != color;
}

/// Small colored capsule mark for a medicine row.
class CapsuleMark extends StatelessWidget {
  const CapsuleMark({super.key, required this.colorIndex, this.form = 'tablet'});
  final int colorIndex;
  final String form;

  @override
  Widget build(BuildContext context) {
    final color = medicineColor(colorIndex);
    final icon = switch (form) {
      'syrup' => Icons.local_drink_outlined,
      'drops' => Icons.water_drop_outlined,
      'inhaler' => Icons.air,
      'injection' => Icons.vaccines_outlined,
      'cream' => Icons.spa_outlined,
      _ => Icons.medication_outlined,
    };
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: color, size: 28),
    );
  }
}
