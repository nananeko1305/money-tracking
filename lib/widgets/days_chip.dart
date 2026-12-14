import 'package:flutter/material.dart';

import '../theme.dart';

/// The "days until the monthly reset" note, as a small chip that sits inside
/// the income card without taking a line of its own.
class DaysChip extends StatelessWidget {
  final String text;
  const DaysChip({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final pal = palette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: pal.bannerBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.hourglass_bottom, size: 13, color: pal.bannerFg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: pal.bannerFg,
            ),
          ),
        ],
      ),
    );
  }
}
