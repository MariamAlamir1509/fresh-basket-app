import 'package:flutter/material.dart';

const kPagePadding = EdgeInsets.all(16);

/// Shared grid layout: adapts the number of columns to the screen width.
const kProductGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 220,
  mainAxisExtent: 290,
  crossAxisSpacing: 12,
  mainAxisSpacing: 12,
);
