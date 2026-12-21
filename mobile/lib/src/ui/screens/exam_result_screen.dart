import 'package:material_ui/material_ui.dart';

import '../../models/attempt.dart';
import '../../models/exam.dart';
import '../../state/app_controller.dart';

enum _ReviewFilter { all, wrong, skipped, correct }

class ExamResultScreen extends StatefulWidget {
  const ExamResultScreen({
    required this.controller,
    required this.attemptId,
    super.key,
  });

  final AppController controller;
  final String attemptId;

  @override
  State<ExamResultScreen> createState() => _ExamResultScreenState();
}

class _ExamResultScreenState extends State<ExamResultScreen> {
  late Future<AttemptResultDetail> _future;
  _ReviewFilter _filter = _ReviewFilter.all;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.repository.getAttemptResult(widget.attemptId);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả bài thi')),
      body: FutureBuilder<AttemptResultDetail>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: cs.error),
                    const SizedBox(height: 12),
                    Text(
                      'Không tải được kết quả: ${snap.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        _future = widget.controller.repository.getAttemptResult(
                          widget.attemptId,
                        );
                      }),
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            );
          }

          final result = snap.data!;
          final s = result.summary;
          final groupMap = <String, QuestionGroup>{
            for (final g in result.groups) g.id: g,
          };

          final filtered = result.questions.where((q) {
            return switch (_filter) {
              _ReviewFilter.all => true,
              _ReviewFilter.correct => q.isCorrect == true,
              _ReviewFilter.wrong =>
                q.selectedOption != null && q.isCorrect == false,
              _ReviewFilter.skipped => q.selectedOption == null,
            };
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1D4ED8), Color(0xFF4F46E5)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.status == 'expired'
                          ? 'Đã tự động chốt do hết giờ'
                          : 'Chấm điểm hoàn tất',
                      style: const TextStyle(
                        color: Color(0xFFDBEAFE),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.examTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      children: [
                        Text(
                          '${s.toeicScore}',
                          key: const Key('result-toeic-score'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.bold,
                            height: 1.0,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 6),
                          child: Text(
                            '/ 495 TOEIC',
                            style: TextStyle(
                              color: Color(0xFFDBEAFE),
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Độ chính xác: ${s.score}% (${s.correctCount}/${s.totalQuestions})',
                      style: const TextStyle(color: Color(0xFFA7F3D0)),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _ResultPill(
                          'Đúng',
                          '${s.correctCount}',
                          const Color(0xFF10B981),
                        ),
                        const SizedBox(width: 8),
                        _ResultPill(
                          'Sai',
                          '${s.wrongCount}',
                          const Color(0xFFF43F5E),
                        ),
                        const SizedBox(width: 8),
                        _ResultPill(
                          'Bỏ qua',
                          '${s.skippedCount}',
                          Colors.white54,
                        ),
                      ],
                    ),
                  ],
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
                        'Thống kê theo Part',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final entry in result.partStats.entries) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${entry.value.correct}/${entry.value.total} '
                              '(${entry.value.accuracyPercent.toStringAsFixed(0)}%)',
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: entry.value.total == 0
                              ? 0
                              : entry.value.correct / entry.value.total,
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text('Tất cả (${s.totalQuestions})'),
                    selected: _filter == _ReviewFilter.all,
                    onSelected: (_) =>
                        setState(() => _filter = _ReviewFilter.all),
                  ),
                  ChoiceChip(
                    label: Text('Sai (${s.wrongCount})'),
                    selected: _filter == _ReviewFilter.wrong,
                    onSelected: (_) =>
                        setState(() => _filter = _ReviewFilter.wrong),
                  ),
                  ChoiceChip(
                    label: Text('Bỏ qua (${s.skippedCount})'),
                    selected: _filter == _ReviewFilter.skipped,
                    onSelected: (_) =>
                        setState(() => _filter = _ReviewFilter.skipped),
                  ),
                  ChoiceChip(
                    label: Text('Đúng (${s.correctCount})'),
                    selected: _filter == _ReviewFilter.correct,
                    onSelected: (_) =>
                        setState(() => _filter = _ReviewFilter.correct),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final q in filtered) ...[
                _ReviewQuestionCard(
                  question: q,
                  group: q.groupId != null ? groupMap[q.groupId!] : null,
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ResultPill extends StatelessWidget {
  const _ResultPill(this.label, this.value, this.border);

  final String label;
  final String value;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewQuestionCard extends StatelessWidget {
  const _ReviewQuestionCard({required this.question, this.group});

  final ReviewQuestion question;
  final QuestionGroup? group;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isSkipped = question.selectedOption == null;
    final isCorrect = question.isCorrect == true;
    final badgeColor = isCorrect
        ? const Color(0xFF059669)
        : (isSkipped ? cs.onSurfaceVariant : cs.error);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Câu ${question.displayIndex} (#${question.questionNumber} · P${question.part})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  isCorrect
                      ? 'Đúng'
                      : (isSkipped
                            ? 'Bỏ qua'
                            : 'Sai (chọn ${question.selectedOption})'),
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (group != null) ...[
              const SizedBox(height: 6),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Đoạn văn — ${group!.title}',
                  style: TextStyle(fontSize: 12, color: cs.primary),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      group!.passageContent,
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              question.content,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 10),
            for (final opt in ['A', 'B', 'C', 'D']) ...[
              Builder(
                builder: (_) {
                  final isKey = question.correctOption == opt;
                  final isPick = question.selectedOption == opt;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: isKey
                          ? const Color(0xFF059669).withValues(alpha: 0.14)
                          : (isPick
                                ? cs.error.withValues(alpha: 0.12)
                                : Colors.transparent),
                      border: Border.all(
                        color: isKey
                            ? const Color(0xFF059669)
                            : (isPick ? cs.error : cs.outlineVariant),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '$opt. ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Expanded(child: Text(question.optionByKey(opt))),
                        if (isKey)
                          const Icon(
                            Icons.check_circle,
                            color: Color(0xFF059669),
                            size: 18,
                          ),
                        if (isPick && !isKey)
                          Icon(Icons.cancel, color: cs.error, size: 18),
                      ],
                    ),
                  );
                },
              ),
            ],
            if (question.hint != null && question.hint!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFD97706).withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Gợi ý: ${question.hint}',
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
