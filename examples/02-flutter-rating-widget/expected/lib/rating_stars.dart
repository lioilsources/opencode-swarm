import 'package:flutter/material.dart';

/// A row of [max] stars; [value] of them are filled.
///
/// Tapping star *i* reports `i`; tapping the current value reports `0`.
/// With [onChanged] == null the widget is read-only.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.value,
    this.max = 5,
    this.onChanged,
    this.size = 32,
    this.color,
  }) : assert(max > 0);

  final int value;
  final int max;
  final ValueChanged<int>? onChanged;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shown = value.clamp(0, max);
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Rating: $value of $max',
      container: true,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= max; i++)
              _Star(
                key: Key('star-$i'),
                filled: i <= shown,
                size: size,
                color: c,
                onTap: onChanged == null ? null : () => onChanged!(i == value ? 0 : i),
              ),
          ],
        ),
      ),
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({super.key, required this.filled, required this.size, required this.color, this.onTap});

  final bool filled;
  final double size;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(filled ? Icons.star : Icons.star_border, size: size, color: color);
    if (onTap == null) return icon;
    return InkResponse(onTap: onTap, radius: size * 0.75, child: icon);
  }
}
