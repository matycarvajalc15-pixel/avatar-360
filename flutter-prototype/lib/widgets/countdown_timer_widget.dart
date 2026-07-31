import 'package:flutter/material.dart';

/// Widget que muestra el tiempo restante durante la grabación.
/// Se torna rojo cuando quedan ≤ 5 segundos.
class CountdownTimerWidget extends StatelessWidget {
  final int seconds;
  const CountdownTimerWidget({super.key, required this.seconds});

  @override
  Widget build(BuildContext context) {
    final isUrgent = seconds <= 5;
    final mm = (seconds ~/ 60).toString().padLeft(2, '0');
    final ss = (seconds  % 60).toString().padLeft(2, '0');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: isUrgent
            ? Colors.red.withOpacity(0.25)
            : Colors.black.withOpacity(0.50),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isUrgent ? Colors.redAccent : Colors.white24,
          width: isUrgent ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isUrgent ? Colors.redAccent : Colors.red,
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.6),
                  blurRadius: 6,
                  spreadRadius: 1,
                )
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$mm:$ss',
            style: TextStyle(
              color: isUrgent ? Colors.redAccent : Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }
}
