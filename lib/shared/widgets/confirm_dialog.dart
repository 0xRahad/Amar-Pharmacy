import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import 'app_text.dart';
import '../../core/theme/app_spacing.dart';

const BoxConstraints _dialogConstraints = BoxConstraints(maxWidth: 360);
const EdgeInsets _titlePadding = EdgeInsets.fromLTRB(20, 20, 20, 8);
const EdgeInsets _contentPadding = EdgeInsets.fromLTRB(20, 0, 20, 8);

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      constraints: _dialogConstraints,
      titlePadding: _titlePadding,
      contentPadding: _contentPadding,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            minimumSize: const Size(0, AppSpacing.buttonHeight),
          ),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: danger
              ? ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<void> showMessageDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      constraints: _dialogConstraints,
      titlePadding: _titlePadding,
      contentPadding: _contentPadding,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            minimumSize: const Size(0, AppSpacing.buttonHeight),
          ),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
}
