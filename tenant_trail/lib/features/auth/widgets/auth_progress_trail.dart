import 'package:material_ui/material_ui.dart';

class AuthProgressTrail extends StatelessWidget {
  final int currentStep;

  const AuthProgressTrail({super.key, required this.currentStep})
    : assert(currentStep >= 1 && currentStep <= 3);

  static const Color _green = Color(0xFF3D7A4F);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStep(1),
          _buildLine(),
          _buildStep(2),
          _buildLine(),
          _buildStep(3),
        ],
      ),
    );
  }

  Widget _buildStep(int step) {
    if (step < currentStep) {
      return _buildCircle(8, _green);
    }

    if (step == currentStep) {
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _green, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF236138).withValues(alpha: 0.4),
              blurRadius: 10,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: _buildCircle(8, _green),
      );
    }

    return _buildCircle(8, Colors.white);
  }

  Widget _buildCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }

  Widget _buildLine() {
    return Container(
      width: 24,
      height: 2,
      color: Colors.white.withValues(alpha: 0.24),
    );
  }
}
