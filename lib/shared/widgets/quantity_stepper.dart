import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class QuantityStepper extends StatefulWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<QuantityStepper> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.value}',
  );

  @override
  void didUpdateWidget(QuantityStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (int.tryParse(_controller.text) != widget.value) {
      _controller.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _set(int value) => widget.onChanged(value.clamp(1, widget.max));

  void _typed(String text) {
    final number = int.tryParse(text);
    if (number == null || number < 1) return;
    _set(number);
    if (number > widget.max) {
      _controller.text = '${widget.max}';
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
  }

  Widget _button(IconData icon, bool enabled, VoidCallback onTap) => InkWell(
    mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
    onTap: enabled ? onTap : null,
    child: SizedBox(
      width: 36,
      height: 36,
      child: Icon(
        icon,
        size: 18,
        color: enabled ? AppColors.pine : AppColors.textSecondary,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(
            Icons.remove_rounded,
            widget.value > 1,
            () => _set(widget.value - 1),
          ),
          SizedBox(
            width: 44,
            child: TextField(
              controller: _controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: Theme.of(context).textTheme.titleSmall,
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: _typed,
            ),
          ),
          _button(
            Icons.add_rounded,
            widget.value < widget.max,
            () => _set(widget.value + 1),
          ),
        ],
      ),
    );
  }
}
