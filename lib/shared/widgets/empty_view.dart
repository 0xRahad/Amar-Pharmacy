import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/strings/app_strings.dart';
import 'app_text.dart';

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message ?? AppStrings.noData,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
