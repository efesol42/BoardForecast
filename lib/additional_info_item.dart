import 'package:flutter/material.dart';

class AdditionalInfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valueText;
  final Color? accentColor;

  const AdditionalInfoItem({
    super.key,
    required this.icon,
    required this.label,
    required this.valueText,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? Theme.of(context).colorScheme.secondary;

    return Column(
      children: [
        Icon(icon, color: accent, size: 22),
        const SizedBox(height: 8),
        Text(
          label.toUpperCase(),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 1.2,
            color: Color(0xBFFFFFFF),
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          valueText,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}

