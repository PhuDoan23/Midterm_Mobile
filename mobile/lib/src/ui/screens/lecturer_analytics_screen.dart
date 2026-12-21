import 'package:material_ui/material_ui.dart';

import '../../models/analytics.dart';
import '../../state/app_controller.dart';

class LecturerAnalyticsScreen extends StatefulWidget {
  const LecturerAnalyticsScreen({
    required this.controller,
    required this.examId,
    super.key,
  });

  final AppController controller;
  final String examId;

  @override
  State<LecturerAnalyticsScreen> createState() =>
      _LecturerAnalyticsScreenState();
}

class _LecturerAnalyticsScreenState extends State<LecturerAnalyticsScreen> {
  late Future<ExamAnalytics> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.repository.getExamAnalytics(widget.examId);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê & Phân tích')),
      body: FutureBuilder<ExamAnalytics>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return Center(child: Text('Lỗi tải thống kê: ${snap.error}'));
          }
          final a = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                a.examTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _StatBox(
                    'Tổng lượt',
                    '${a.totalAttempts}',
                    '${a.completedAttempts} đã nộp',
                  ),
                  _StatBox(
                    'Điểm TB',
                    '${a.averageScore}%',
                    'Cao: ${a.highestScore}% · Thấp: ${a.lowestScore}%',
                  ),
                  _StatBox(
                    'TOEIC TB',
                    '${a.averageToeicScore}',
                    'Trên thang 495',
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
                        'Độ chính xác theo Part',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final entry in a.partAccuracy.entries) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(entry.key),
                            Text(
                              '${entry.value}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: (entry.value / 100).clamp(0.0, 1.0),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Top 10 câu sai nhiều nhất',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: cs.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (a.topWrongQuestions.isEmpty)
                        const Text('Chưa có dữ liệu câu sai.')
                      else
                        for (final item in a.topWrongQuestions)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Câu ${item.questionNumber} (P${item.part}) — KEY: ${item.correctOption}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              item.content,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(
                              '${item.wrongCount}/${item.answeredCount}\n(${item.wrongRate}%)',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: cs.error,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Lượt làm bài gần đây',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final r in a.recentAttempts)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(r.studentName ?? r.studentEmail),
                          subtitle: Text(
                            '${r.studentEmail} · Đúng ${r.correctCount} / Sai ${r.wrongCount} / Bỏ qua ${r.skippedCount}',
                          ),
                          trailing: Text(
                            '${r.toeicScore}/495\n(${r.score}%)',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontWeight: FontWeight.bold),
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

class _StatBox extends StatelessWidget {
  const _StatBox(this.label, this.value, this.sub);

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 150, maxWidth: 260),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(sub, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
