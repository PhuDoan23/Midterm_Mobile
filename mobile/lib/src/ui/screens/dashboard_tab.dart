import 'package:material_ui/material_ui.dart';

import '../../models/attempt.dart';
import '../../models/exam.dart';
import '../../state/app_controller.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({
    required this.controller,
    required this.onNavigateTab,
    super.key,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  late Future<(List<ExamSummary>, List<AttemptHistoryItem>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<ExamSummary>, List<AttemptHistoryItem>)> _load() async {
    final repo = widget.controller.repository;
    final exams = await repo.listPublishedExams();
    final attempts = await repo.listMyAttempts();
    return (exams, attempts);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final user = ctrl.user;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<(List<ExamSummary>, List<AttemptHistoryItem>)>(
        future: _future,
        builder: (context, snap) {
          final exams = snap.data?.$1 ?? const [];
          final attempts = snap.data?.$2 ?? const [];
          final completed = attempts.where((a) => !a.isInProgress).toList();
          final bestToeic = completed.isEmpty
              ? 0
              : completed
                    .map((a) => a.toeicScore)
                    .reduce((a, b) => a > b ? a : b);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1D4ED8), Color(0xFF4338CA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Xin chào, ${user?.displayName ?? ''}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ctrl.isLecturer
                          ? 'Quản lý đề thi, xem trước/sửa nội dung, kích hoạt ca thi và xem Top 10 câu sai.'
                          : 'Luyện thi TOEIC Reading 100 câu / 75 phút, lưu tạm tự động và chấm điểm tức thì.',
                      style: const TextStyle(
                        color: Color(0xFFDBEAFE),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => widget.onNavigateTab(1),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Vào phòng thi'),
                        ),
                        if (ctrl.isLecturer)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                            ),
                            onPressed: () => widget.onNavigateTab(3),
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Quản lý đề thi'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (snap.hasError)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Không tải được dữ liệu: ${snap.error}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _refresh,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _KpiCard(
                    label: 'Đề đang mở',
                    value: snap.connectionState == ConnectionState.waiting
                        ? '...'
                        : '${exams.length}',
                    icon: Icons.menu_book,
                    color: const Color(0xFF2563EB),
                  ),
                  _KpiCard(
                    label: 'Lượt làm bài',
                    value: snap.connectionState == ConnectionState.waiting
                        ? '...'
                        : '${attempts.length}',
                    icon: Icons.history,
                    color: const Color(0xFF059669),
                  ),
                  _KpiCard(
                    label: 'TOEIC cao nhất',
                    value: bestToeic > 0 ? '$bestToeic/495' : '—',
                    icon: Icons.emoji_events,
                    color: const Color(0xFFD97706),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Trạng thái kết nối',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ctrl.config.isDemo
                            ? '• Chế độ Demo offline — mọi dữ liệu lưu trên thiết bị.\n• Chưa kết nối FastAPI hoặc dịch vụ Firebase từ xa.'
                            : '• Kết nối máy chủ FastAPI: ${ctrl.config.apiBaseUrl}\n• Không tự fallback sang dữ liệu Demo khi lỗi mạng.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 145, maxWidth: 260),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 10),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
