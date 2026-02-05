import 'package:flutter/material.dart';

// Material 3 风格评分组件
class M3RatingBar extends StatefulWidget {
  const M3RatingBar({
    super.key,
    required this.value,
    required this.onChanged,
    this.itemCount = 5,
    this.itemSize = 36,
    this.allowHalf = true,
    this.gap = 8,
    this.activeColor,
    this.inactiveColor,
    this.enabled = true,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final int itemCount;
  final double itemSize;
  final bool allowHalf;
  final double gap;
  final Color? activeColor;
  final Color? inactiveColor;
  final bool enabled;

  @override
  State<M3RatingBar> createState() => _M3RatingBarState();
}

class _M3RatingBarState extends State<M3RatingBar> {
  double _currentValue = 0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant M3RatingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _currentValue = widget.value;
    }
  }

  void _updateValue(double value) {
    final clamped =
        value.clamp(0.0, widget.itemCount.toDouble()).toDouble();
    if (clamped == _currentValue) return;
    setState(() {
      _currentValue = clamped;
    });
    widget.onChanged(clamped);
  }

  void _handleTap(Offset localPosition, int index) {
    if (!widget.enabled) return;
    if (!widget.allowHalf) {
      _updateValue(index + 1.0);
      return;
    }
    final isHalf = localPosition.dx <= widget.itemSize / 2;
    _updateValue(index + (isHalf ? 0.5 : 1.0));
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;
    final box = context.findRenderObject();
    if (box is! RenderBox) return;
    final local = box.globalToLocal(details.globalPosition);
    final totalWidth =
        widget.itemCount * widget.itemSize + (widget.itemCount - 1) * widget.gap;
    if (local.dx < 0 || local.dx > totalWidth) return;

    final unit = widget.itemSize + widget.gap;
    final index = (local.dx / unit).floor().clamp(0, widget.itemCount - 1);
    final dxInStar = local.dx - (index * unit);
    if (widget.allowHalf) {
      final half = dxInStar <= widget.itemSize / 2 ? 0.5 : 1.0;
      _updateValue(index + half);
    } else {
      _updateValue(index + 1.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final active = widget.activeColor ?? colorScheme.tertiary;
    final inactive =
        widget.inactiveColor ?? colorScheme.outlineVariant.withOpacity(0.9);

    return GestureDetector(
      onHorizontalDragUpdate: widget.enabled ? _handleDragUpdate : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(widget.itemCount, (index) {
          final filled = _currentValue >= index + 1;
          final halfFilled =
              !filled && widget.allowHalf && _currentValue >= index + 0.5;
          final scale = filled || halfFilled ? 1.06 : 1.0;

          return Padding(
            padding: EdgeInsets.only(right: index == widget.itemCount - 1 ? 0 : widget.gap),
            child: Material(
              color: Colors.transparent,
              child: InkResponse(
                onTapDown: widget.enabled
                    ? (details) => _handleTap(details.localPosition, index)
                    : null,
                radius: widget.itemSize * 0.75,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  scale: scale,
                  child: Icon(
                    filled
                        ? Icons.star
                        : (halfFilled ? Icons.star_half : Icons.star_outline),
                    size: widget.itemSize,
                    color: filled || halfFilled ? active : inactive,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
