import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';

class LoadingGrid extends StatelessWidget {
  const LoadingGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return GridView.builder(
      padding: kPagePadding,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: kProductGridDelegate,
      itemCount: 6,
      itemBuilder: (context, index) => DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
