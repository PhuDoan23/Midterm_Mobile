import 'package:material_ui/material_ui.dart';

import '../../models/attempt.dart';
import '../../state/app_controller.dart';
import 'exam_result_screen.dart';
import 'exam_room_screen.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({required this.controller, super.key});

  final AppController controller;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  late Future<List<AttemptHistoryItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.repository.listMyAttempts();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.controller.repository.listMyAttempts();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<AttemptHistoryItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Lỗi tải lịch sử: ${snap.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Center(
                  child: FilledButton(
                    onPressed: _refresh,
                    child: const Text('Thử lại'),
                  ),
                ),
              ],
            );
          }
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 48),
                Icon(Icons.history, size: 56, color: cs.onSurfaceVariant),
                const SizedBox(height: 12),
                const Text(
                  'Chưa có lượt làm bài nào',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final a = items[i];
              final statusLabel = a.isInProgress
                  ? 'Đang làm'
                  : (a.status == 'expired' ? 'Hết giờ' : 'Đã nộp');
              final statusColor = a.isInProgress
                  ? const Color(0xFFD97706)
                  : (a.status == 'expired'
                        ? cs.error
                        : const Color(0xFF059669));
              final ts = (a.submittedAt ?? a.startedAt).toLocal();
              final dateStr =
                  '${ts.day.toString().padLeft(2, '0')}/${ts.month.toString().padLeft(2, '0')}/${ts.year} '
                  '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}';

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              a.examTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (!a.isInProgress) ...[
                            Text(
                              'TOEIC: ${a.toeicScore}/495',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: cs.primary,
                              ),
                            ),
                            Text('Tỷ lệ: ${a.score}%'),
                            Text(
                              'Đúng ${a.correctCount} · Sai ${a.wrongCount} · Bỏ qua ${a.skippedCount}',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                          Text(
                            dateStr,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: a.isInProgress
                            ? FilledButton.icon(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ExamRoomScreen(
                                        controller: widget.controller,
                                        attemptId: a.id,
                                      ),
                                    ),
                                  );
                                  if (mounted) await _refresh();
                                },
                                icon: const Icon(Icons.play_arrow, size: 18),
                                label: const Text('Tiếp tục'),
                              )
                            : OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ExamResultScreen(
                                      controller: widget.controller,
                                      attemptId: a.id,
                                    ),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                ),
                                label: const Text('Xem kết quả'),
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
