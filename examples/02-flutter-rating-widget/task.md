# `RatingStars` widget (Flutter)

Create a reusable star-rating widget in `lib/rating_stars.dart` and use it in `lib/main.dart` (a demo screen holding the value in a `StatefulWidget`).

## API (tests depend on it)
```dart
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.value, this.max = 5, this.onChanged, this.size = 32, this.color});
  final int value;                 // 0..max, clamp out-of-range values for display
  final int max;                   // > 0 (assert)
  final ValueChanged<int>? onChanged; // null => read-only
  final double size;
  final Color? color;              // default: Theme.of(context).colorScheme.primary
}
```

## Behaviour
- Renders `max` stars in a `Row` (`mainAxisSize: MainAxisSize.min`); star *i* (1-based) has `Key('star-$i')`.
- Star *i* shows `Icons.star` when `i <= value`, otherwise `Icons.star_border`.
- Tapping star *i* calls `onChanged(i)`; tapping the star equal to the current `value` calls `onChanged(0)` (clears the rating).
- Read-only (`onChanged == null`): tapping does nothing and stars are not focusable buttons.
- Semantics: the whole widget has a label `'Rating: $value of $max'`.

## Done when
`flutter test` passes with `tests/rating_stars_test.dart` copied to `test/`, and `flutter analyze` reports no errors.
