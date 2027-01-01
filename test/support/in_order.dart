import 'dart:math';

/// Keeps questions and choices in the order they are written: `List.shuffle`
/// then swaps every item with itself.
class InOrder implements Random {
  const InOrder();

  @override
  int nextInt(int max) => max - 1;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}
