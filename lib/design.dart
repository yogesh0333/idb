import 'package:flutter/material.dart';

import 'visits.dart';

const paper = Color(0xfff8f9f5);
const forest = Color(0xff123e35);
const ink = Color(0xff182e28);
const muted = Color(0xff5b6f67);
const line = Color(0xffdde4db);
const lime = Color(0xffd3f778);
const mint = Color(0xffe6f4e8);
const amber = Color(0xff905209);
const honey = Color(0xfffff1d9);

TextStyle type(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w500,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color,
  letterSpacing: size >= 22 ? -0.8 : -0.12,
  height: 1.3,
);

extension OutcomeStyle on Outcome {
  IconData get icon => switch (this) {
    Outcome.order => Icons.shopping_bag_outlined,
    Outcome.followUp => Icons.event_repeat_rounded,
    Outcome.noOrder => Icons.remove_shopping_cart_outlined,
    Outcome.closed => Icons.lock_outline_rounded,
  };

  Color get tint => switch (this) {
    Outcome.order => mint,
    Outcome.followUp => const Color(0xffe6edff),
    Outcome.noOrder => honey,
    Outcome.closed => const Color(0xffefeaf6),
  };

  Color get color => switch (this) {
    Outcome.order => const Color(0xff146447),
    Outcome.followUp => const Color(0xff365bab),
    Outcome.noOrder => amber,
    Outcome.closed => const Color(0xff73538b),
  };
}

class ActionBar extends StatelessWidget {
  const ActionBar(this.label, this.icon, this.onPressed, {super.key});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 24, color: onPressed == null ? muted : lime),
      label: Text(label),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        textStyle: type(17, weight: FontWeight.bold),
      ),
    ),
  );
}
