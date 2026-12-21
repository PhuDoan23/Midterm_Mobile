import 'package:material_ui/material_ui.dart';

import '../../models/exam.dart';
import '../../state/app_controller.dart';

class LecturerExamEditScreen extends StatefulWidget {
  const LecturerExamEditScreen({
    required this.controller,
    required this.examId,
    super.key,
  });

  final AppController controller;
  final String examId;

  @override
  State<LecturerExamEditScreen> createState() => _LecturerExamEditScreenState();
}

class _LecturerExamEditScreenState extends State<LecturerExamEditScreen> {
  late Future<ExamDetailAdmin> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.repository.getExamDetailAdmin(widget.examId);
  }

  Future<void> _reload() async {
    setState(() {
      _future = widget.controller.repository.getExamDetailAdmin(widget.examId);
    });
    await _future;
  }

  Future<void> _editMeta(ExamSummary s) async {
    final titleCtrl = TextEditingController(text: s.title);
    final descCtrl = TextEditingController(text: s.description ?? '');
    final durCtrl = TextEditingController(text: '${s.durationMinutes}');
    var shufQ = s.shuffleQuestions;
    var shufA = s.shuffleAnswers;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Sửa thông tin đề'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Tiêu đề'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Mô tả'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: durCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Thời lượng (phút)',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: shufQ,
                  title: const Text('Cho phép đảo câu hỏi'),
                  onChanged: (v) => setLocal(() => shufQ = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: shufA,
                  title: const Text('Cho phép đảo đáp án'),
                  onChanged: (v) => setLocal(() => shufA = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await widget.controller.repository.updateExam(
        widget.examId,
        title: titleCtrl.text.trim(),
        description: descCtrl.text.trim(),
        durationMinutes: int.tryParse(durCtrl.text) ?? s.durationMinutes,
        shuffleQuestions: shufQ,
        shuffleAnswers: shufA,
      );
      await _reload();
    }
    titleCtrl.dispose();
    descCtrl.dispose();
    durCtrl.dispose();
  }

  Future<void> _editQuestion(QuestionAdmin q) async {
    final contentCtrl = TextEditingController(text: q.content);
    final aCtrl = TextEditingController(text: q.optionA);
    final bCtrl = TextEditingController(text: q.optionB);
    final cCtrl = TextEditingController(text: q.optionC);
    final dCtrl = TextEditingController(text: q.optionD);
    final hintCtrl = TextEditingController(text: q.hint ?? '');
    var keyVal = q.correctOption;
    var shufQ = q.shuffleQuestion;
    var shufA = q.shuffleAnswers;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Sửa câu ${q.questionNumber}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Nội dung'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: aCtrl,
                  decoration: const InputDecoration(labelText: 'A'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: bCtrl,
                  decoration: const InputDecoration(labelText: 'B'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: cCtrl,
                  decoration: const InputDecoration(labelText: 'C'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: dCtrl,
                  decoration: const InputDecoration(labelText: 'D'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: keyVal,
                  decoration: const InputDecoration(
                    labelText: 'Đáp án đúng (KEY)',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'A', child: Text('A')),
                    DropdownMenuItem(value: 'B', child: Text('B')),
                    DropdownMenuItem(value: 'C', child: Text('C')),
                    DropdownMenuItem(value: 'D', child: Text('D')),
                  ],
                  onChanged: (v) => setLocal(() => keyVal = v ?? 'A'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: hintCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Gợi ý (HINT)'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: shufQ,
                  title: const Text('Cho phép đảo vị trí câu'),
                  onChanged: (v) => setLocal(() => shufQ = v ?? true),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: shufA,
                  title: const Text('Cho phép đảo đáp án'),
                  onChanged: (v) => setLocal(() => shufA = v ?? true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await widget.controller.repository.updateQuestion(
        widget.examId,
        q.id,
        content: contentCtrl.text.trim(),
        optionA: aCtrl.text.trim(),
        optionB: bCtrl.text.trim(),
        optionC: cCtrl.text.trim(),
        optionD: dCtrl.text.trim(),
        correctOption: keyVal,
        hint: hintCtrl.text.trim(),
        shuffleQuestion: shufQ,
        shuffleAnswers: shufA,
      );
      await _reload();
    }
    contentCtrl.dispose();
    aCtrl.dispose();
    bCtrl.dispose();
    cCtrl.dispose();
    dCtrl.dispose();
    hintCtrl.dispose();
  }

  Future<void> _editGroup(QuestionGroup g) async {
    final titleCtrl = TextEditingController(text: g.title);
    final passageCtrl = TextEditingController(text: g.passageContent);
    var shufQ = g.shuffleQuestions;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Sửa đoạn văn ${g.groupCode}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Tiêu đề nhóm'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passageCtrl,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung đoạn văn',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: shufQ,
                  title: const Text('Đảo câu trong nhóm'),
                  onChanged: (v) => setLocal(() => shufQ = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await widget.controller.repository.updateGroup(
        widget.examId,
        g.id,
        title: titleCtrl.text.trim(),
        passageContent: passageCtrl.text,
        shuffleQuestions: shufQ,
      );
      await _reload();
    }
    titleCtrl.dispose();
    passageCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExamDetailAdmin>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting || !snap.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Xem trước & Sửa đề')),
            body: snap.hasError
                ? Center(child: Text('Lỗi: ${snap.error}'))
                : const Center(child: CircularProgressIndicator()),
          );
        }
        final exam = snap.data!;
        final part5 = exam.questions.where((q) => q.part == 5).toList();
        final part6 = exam.groups.where((g) => g.part == 6).toList();
        final part7 = exam.groups.where((g) => g.part == 7).toList();

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(exam.summary.title),
              actions: [
                IconButton(
                  tooltip: 'Sửa thông tin đề',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => _editMeta(exam.summary),
                ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(text: 'Part 5 (${part5.length})'),
                  Tab(text: 'Part 6 (${part6.length} nhóm)'),
                  Tab(text: 'Part 7 (${part7.length} nhóm)'),
                ],
              ),
            ),
            body: Column(
              children: [
                if (exam.summary.attemptCount > 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    child: Text(
                      'Lưu ý: Đề thi đã có ${exam.summary.attemptCount} lượt làm bài. Cẩn trọng khi chỉnh sửa đáp án hoặc nội dung.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    children: [
                      ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: part5.length,
                        itemBuilder: (_, i) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              'Câu ${part5[i].questionNumber}: ${part5[i].content}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              'KEY: ${part5[i].correctOption} · ${part5[i].hint ?? ""}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _editQuestion(part5[i]),
                            ),
                          ),
                        ),
                      ),
                      _buildGroupList(exam, part6),
                      _buildGroupList(exam, part7),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGroupList(ExamDetailAdmin exam, List<QuestionGroup> groups) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: groups.length,
      itemBuilder: (_, i) {
        final g = groups[i];
        final qs = exam.questions.where((q) => q.groupId == g.id).toList();
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            title: Text(
              'Nhóm ${g.groupCode} — ${g.title}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editGroup(g),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Text(
                  g.passageContent,
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ),
              for (final q in qs)
                ListTile(
                  dense: true,
                  title: Text('Câu ${q.questionNumber}: ${q.content}'),
                  subtitle: Text('KEY: ${q.correctOption}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: () => _editQuestion(q),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
