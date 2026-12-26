import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Goes back, or opens [fallbackRoute] when there is no previous screen.
class CustomBackButton extends StatelessWidget {
  const CustomBackButton({super.key, required this.fallbackRoute, this.color = Colors.black});

  final String fallbackRoute;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.arrow_back, color: color),
      tooltip: 'Back',
      onPressed: () => context.canPop() ? context.pop() : context.go(fallbackRoute),
    );
  }
}
