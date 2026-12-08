import 'package:material_ui/material_ui.dart';

import '../../../core/strings/app_strings.dart';
import '../../../shared/layouts/desktop_shell.dart';
import '../../../shared/widgets/app_sidebar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _items = [
    SidebarItem(
      id: 'dashboard',
      label: AppStrings.dashboard,
      icon: Icons.dashboard_rounded,
    ),
  ];

  String _selectedId = _items.first.id;

  @override
  Widget build(BuildContext context) {
    return DesktopShell(
      items: _items,
      selectedId: _selectedId,
      onSelected: (id) => setState(() => _selectedId = id),
      title: _items.firstWhere((item) => item.id == _selectedId).label,
      child: const SizedBox.shrink(),
    );
  }
}
