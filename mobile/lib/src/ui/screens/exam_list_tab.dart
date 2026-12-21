import 'package:material_ui/material_ui.dart';

import '../../models/exam.dart';
import '../../state/app_controller.dart';
import 'exam_room_screen.dart';

class ExamListTab extends StatefulWidget {
  const ExamListTab({required this.controller, super.key});

  final AppController controller;

  @override
  State<ExamListTab> createState() => _ExamListTabState();
}

class _ExamListTabState extends State<ExamListTab> {
  late Future<List<ExamSummary>> _future;
  String? _startingExamId;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.repository.listPublishedExams();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.controller.repository.listPublishedExams();
    });
    await _future;
  }

  Future<void> _startExam(ExamSummary exam) async {
    if (_startingExamId != null) return;
    setState(() => _startingExamId = exam.id);
    try {
      final session = await widget.controller.repository.startExam(exam.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExamRoomScreen(
            controller: widget.controller,
            attemptId: session.id,
          ),
        ),
      );
      if (mounted) await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Không thể mở đề thi: $e')));
    } finally {
      if (mounted) setState(() => _startingExamId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<ExamSummary>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Icon(Icons.error_outline, size: 48, color: cs.error),
                const SizedBox(height: 12),
                Text(
                  'Lỗi tải danh sách đề thi:\n${snap.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Center(
                  child: FilledButton(
                    onPressed: _refresh,
                    child: const Text('Thử lại'),
                  ),
                ),
              ],
            );
          }
          final exams = snap.data ?? const [];
          if (exams.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 48),
                Icon(
                  Icons.menu_book_outlined,
                  size: 56,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Chưa có đề thi nào được xuất bản',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Vui lòng quay lại sau khi giảng viên kích hoạt ca thi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: exams.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final exam = exams[index];
              final busy = _startingExamId == exam.id;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF059669),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Đang mở',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (exam.shuffleQuestions || exam.shuffleAnswers)
                            const Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(Icons.shuffle, size: 14),
                              label: Text(
                                'Trộn đề',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        exam.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (exam.description != null &&
                          exam.description!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          exam.description!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _MetaPill(
                            Icons.timer_outlined,
                            '${exam.durationMinutes} phút',
                          ),
                          _MetaPill(
                            Icons.quiz_outlined,
                            '${exam.questionCount} câu',
                          ),
                          _MetaPill(
                            Icons.layers_outlined,
                            'P5:${exam.part5Count} · P6:${exam.part6Count} · P7:${exam.part7Count}',
                          ),
                          _MetaPill(
                            Icons.people_outline,
                            '${exam.attemptCount} lượt',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: Key('start-exam-${exam.id}'),
                          onPressed: busy ? null : () => _startExam(exam),
                          icon: busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.play_arrow),
                          label: const Text('Bắt đầu / Tiếp tục làm bài'),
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

class _MetaPill extends StatelessWidget {
  const _MetaPill(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: cs.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
