import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

const String _letterAsset = 'assets/images/home_letter.jpg';
const Color _paperColor = Color(0xFFFDFCF8);

class LetterSheet extends StatelessWidget {
  const LetterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _paperColor,
        boxShadow: [
          BoxShadow(
            color: AppColors.of(context).ink.withValues(alpha: 0.15),
            offset: const Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Image.asset(
        _letterAsset,
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        excludeFromSemantics: true,
      ),
    );
  }
}
