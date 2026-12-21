import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import 'dashboard_tab.dart';
import 'exam_list_tab.dart';
import 'history_tab.dart';
import 'lecturer_exams_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({required this.controller, super.key});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isLecturer = ctrl.isLecturer;
    final cs = Theme.of(context).colorScheme;

    final tabs = <({Widget body, NavigationDestination dest})>[
      (
        body: DashboardTab(
          controller: ctrl,
          onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        ),
        dest: const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Trang chủ',
        ),
      ),
      (
        body: ExamListTab(controller: ctrl),
        dest: const NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book),
          label: 'Đề thi',
        ),
      ),
      (
        body: HistoryTab(controller: ctrl),
        dest: const NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history),
          label: 'Lịch sử',
        ),
      ),
      if (isLecturer)
        (
          body: LecturerExamsTab(controller: ctrl),
          dest: const NavigationDestination(
            icon: Icon(Icons.upload_file_outlined),
            selectedIcon: Icon(Icons.upload_file),
            label: 'Quản lý',
          ),
        ),
    ];

    final safeIdx = _selectedIndex.clamp(0, tabs.length - 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOEIC Reading Studio',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                Text(
                  ctrl.config.modeBadgeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: ctrl.config.isDemo
                        ? const Color(0xFFB45309)
                        : const Color(0xFF047857),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    isLecturer ? 'Giảng viên' : 'Học viên',
                    style: const TextStyle(fontSize: 11),
                  ),
                  avatar: Icon(
                    isLecturer ? Icons.admin_panel_settings : Icons.school,
                    size: 16,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Đăng xuất',
                icon: const Icon(Icons.logout),
                onPressed: () => ctrl.logout(),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: cs.outlineVariant),
            ),
          ),
          body: isWide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: safeIdx,
                      onDestinationSelected: (i) =>
                          setState(() => _selectedIndex = i),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final t in tabs)
                          NavigationRailDestination(
                            icon: t.dest.icon,
                            selectedIcon: t.dest.selectedIcon,
                            label: Text(t.dest.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: tabs[safeIdx].body),
                  ],
                )
              : tabs[safeIdx].body,
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: safeIdx,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  destinations: [for (final t in tabs) t.dest],
                ),
        );
      },
    );
  }
}
