import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Animation Lottie déjà fournie dans `assets/animations`.
/// Elle boucle pour rester vivante, sauf si [repeat] est faux.
class SiphoLottie extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  final bool repeat;

  const SiphoLottie({
    super.key,
    required this.asset,
    this.width,
    this.height,
    this.repeat = true,
  });

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      asset,
      width: width,
      height: height,
      repeat: repeat,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
}
