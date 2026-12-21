import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';
import '../../models/exam.dart';
import '../../state/app_controller.dart';
import 'lecturer_analytics_screen.dart';
import 'lecturer_exam_edit_screen.dart';

class LecturerExamsTab extends StatefulWidget {
  const LecturerExamsTab({required this.controller, super.key});

  final AppController controller;

  @override
  State<LecturerExamsTab> createState() => _LecturerExamsTabState();
}

class _LecturerExamsTabState extends State<LecturerExamsTab> {
  late Future<List<ExamSummary>> _future;
  bool _importing = false;
  final _prefixCtrl = TextEditingController();
  String? _importErrorMsg;
  List<ImportErrorDetail> _importErrors = const [];

  @override
  void initState() {
    super.initState();
    _future = widget.controller.repository.listAllExams();
  }

  @override
  void dispose() {
    _prefixCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = widget.controller.repository.listAllExams();
    });
    await _future;
  }

  Future<void> _pickAndImportDocx() async {
    if (_importing) return;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['docx'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final bytes = await file.readAsBytes();

      setState(() {
        _importing = true;
        _importErrorMsg = null;
        _importErrors = const [];
      });

      final res = await widget.controller.repository.importDocx(
        filename: file.name,
        bytes: bytes,
        expectedPrefix: _prefixCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.message)));
      await _refresh();
    } on ImportValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _importErrorMsg = e.message;
        _importErrors = e.errors;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _importErrorMsg = 'Import thất bại: $e';
        _importErrors = const [];
      });
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _togglePublish(ExamSummary exam) async {
    try {
      final updated = await widget.controller.repository.publishExam(
        exam.id,
        isPublished: !exam.isPublished,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.isPublished
                ? 'Đã xuất bản ca thi: ${updated.title}'
                : 'Đã ẩn ca thi: ${updated.title}',
          ),
        ),
      );
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi cập nhật trạng thái: $e')));
    }
  }

  Future<void> _deleteExam(ExamSummary exam) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa đề thi'),
        content: Text(
          'Xóa vĩnh viễn đề "${exam.title}" cùng toàn bộ câu hỏi và lượt thi liên quan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.controller.repository.deleteExam(exam.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã xóa đề thi.')));
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi xóa đề: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = widget.controller.config.isDemo;
    final cs = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.upload_file, color: Color(0xFF6D28D9)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isDemo
                              ? 'Import DOCX (mô phỏng Demo)'
                              : 'Import đề thi DOCX (FastAPI thật)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isDemo
                        ? 'Chế độ Demo chỉ mô phỏng kiểm tra tên file và clone bộ đề mẫu; không parse XML DOCX thật.'
                        : 'Gửi bytes file .docx qua multipart POST /api/v1/exams/import. Nếu có lỗi parser, backend rollback toàn bộ.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _prefixCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tiền tố MSSV kiểm tra (tùy chọn)',
                      hintText: 'VD: 2386400700',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _importing ? null : _pickAndImportDocx,
                    icon: _importing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.attach_file),
                    label: Text(
                      isDemo
                          ? 'Chọn file .docx (mô phỏng)'
                          : 'Chọn & Import .docx',
                    ),
                  ),
                  if (_importErrorMsg != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _importErrorMsg!,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: cs.onErrorContainer,
                            ),
                          ),
                          if (_importErrors.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            for (final err in _importErrors)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• Dòng ${err.line ?? "-"} [${err.tag ?? "ERROR"}]: ${err.message}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onErrorContainer,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<ExamSummary>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Lỗi tải danh sách: ${snap.error}'),
                  ),
                );
              }
              final exams = snap.data ?? const [];
              if (exams.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Chưa có đề thi nào trong hệ thống.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final exam in exams) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    exam.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    exam.isPublished ? 'Đang mở' : 'Bản nháp',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${exam.durationMinutes} phút · ${exam.questionCount} câu '
                              '(P5:${exam.part5Count}, P6:${exam.part6Count}, P7:${exam.part7Count}) · '
                              '${exam.attemptCount} lượt thi',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: () => _togglePublish(exam),
                                  icon: Icon(
                                    exam.isPublished
                                        ? Icons.lock_outline
                                        : Icons.public,
                                    size: 18,
                                  ),
                                  label: Text(
                                    exam.isPublished ? 'Ẩn ca' : 'Xuất bản',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => LecturerExamEditScreen(
                                          controller: widget.controller,
                                          examId: exam.id,
                                        ),
                                      ),
                                    );
                                    if (mounted) await _refresh();
                                  },
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Xem/Sửa'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => LecturerAnalyticsScreen(
                                        controller: widget.controller,
                                        examId: exam.id,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.bar_chart, size: 18),
                                  label: const Text('Thống kê'),
                                ),
                                IconButton(
                                  tooltip: 'Xóa đề',
                                  color: cs.error,
                                  onPressed: () => _deleteExam(exam),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
