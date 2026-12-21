import 'package:material_ui/material_ui.dart';

import '../../core/scoring.dart';
import '../../models/exam.dart';
import '../../state/app_controller.dart';
import '../../state/exam_session_controller.dart';
import 'exam_result_screen.dart';

class ExamRoomScreen extends StatefulWidget {
  const ExamRoomScreen({
    required this.controller,
    required this.attemptId,
    this.sessionControllerOverride,
    super.key,
  });

  final AppController controller;
  final String attemptId;
  final ExamSessionController? sessionControllerOverride;

  @override
  State<ExamRoomScreen> createState() => _ExamRoomScreenState();
}

class _ExamRoomScreenState extends State<ExamRoomScreen>
    with WidgetsBindingObserver {
  late final ExamSessionController _session;
  bool _ownsSession = true;
  bool _navigatedToResult = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.sessionControllerOverride != null) {
      _session = widget.sessionControllerOverride!;
      _ownsSession = false;
    } else {
      _session = ExamSessionController(
        repository: widget.controller.repository,
        draftStorage: widget.controller.draftStorage,
        userId: widget.controller.user?.id ?? 'anonymous',
        attemptId: widget.attemptId,
      );
    }
    _session.addListener(_onSessionChange);
    _session.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _session.onAppResumed();
    }
  }

  void _onSessionChange() {
    if (!mounted || _navigatedToResult) return;
    if (_session.finalResult != null ||
        (_session.session != null && !_session.session!.isInProgress)) {
      _navigatedToResult = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ExamResultScreen(
            controller: widget.controller,
            attemptId: widget.attemptId,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSessionChange);
    if (_ownsSession) _session.dispose();
    super.dispose();
  }

  Future<void> _confirmSubmit() async {
    final answered = _session.answeredCount;
    final unanswered = _session.unansweredCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            if (unanswered > 0)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFD97706),
                ),
              ),
            const Expanded(child: Text('Xác nhận nộp bài thi')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _CountBox(
                    label: 'Đã chọn',
                    value: '$answered',
                    color: const Color(0xFF059669),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CountBox(
                    label: 'Bỏ trống',
                    value: '$unanswered',
                    color: const Color(0xFFD97706),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              unanswered > 0
                  ? 'Bạn vẫn còn $unanswered câu chưa trả lời. Các câu bỏ trống sẽ tính 0 điểm. Bạn chắc chắn muốn nộp bài?'
                  : 'Bạn đã trả lời đủ tất cả câu hỏi. Nhấn xác nhận để chấm điểm ngay.',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            key: const Key('confirm-submit-btn'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận nộp'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final result = await _session.submit();
      if (result == null && mounted && _session.errorMessage != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_session.errorMessage!)));
      }
    }
  }

  void _openPaletteSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => AnimatedBuilder(
          animation: _session,
          builder: (_, _) => _PalettePanel(
            session: _session,
            scrollController: scrollCtrl,
            onPick: (idx) {
              _session.goToIndex(idx);
              Navigator.pop(ctx);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _session,
      builder: (context, _) {
        if (_session.loading) {
          return Scaffold(
            appBar: AppBar(title: const Text('Đang tải phòng thi...')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final session = _session.session;
        if (session == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Phòng thi')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: cs.error),
                    const SizedBox(height: 12),
                    Text(
                      _session.errorMessage ?? 'Không tải được lượt làm bài.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _session.load,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final q = _session.currentQuestion;
        final group = _session.currentGroup;
        final timerColor = _session.isCritical
            ? cs.error
            : (_session.isWarning ? const Color(0xFFD97706) : cs.primary);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Text(
              session.examTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: timerColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: timerColor.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: timerColor),
                    const SizedBox(width: 3),
                    Text(
                      formatCountdown(_session.remainingSeconds),
                      key: const Key('exam-timer'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: timerColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Phiếu câu hỏi',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.grid_view_rounded, size: 22),
                onPressed: _openPaletteSheet,
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: TextButton(
                  key: const Key('submit-exam-btn'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: (_session.locked || _session.submitting)
                      ? null
                      : _confirmSubmit,
                  child: const Text(
                    'Nộp bài',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: _SaveStatusRow(session: _session),
              ),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (_session.pendingExpireSubmit ||
                    (_session.locked &&
                        _session.errorMessage != null &&
                        _session.finalResult == null))
                  MaterialBanner(
                    key: const Key('expire-submit-error-banner'),
                    backgroundColor: cs.errorContainer,
                    leading: Icon(Icons.cloud_off, color: cs.onErrorContainer),
                    content: Text(
                      _session.errorMessage ??
                          'Hết giờ làm bài. Không thể đồng bộ nộp bài ngay.',
                      style: TextStyle(
                        color: cs.onErrorContainer,
                        fontSize: 13,
                      ),
                    ),
                    actions: [
                      FilledButton.tonal(
                        key: const Key('retry-expire-submit-btn'),
                        onPressed: _session.submitting
                            ? null
                            : _session.retrySubmitExpired,
                        child: Text(
                          _session.submitting
                              ? 'Đang gửi...'
                              : 'Thử đồng bộ lại',
                        ),
                      ),
                    ],
                  ),
                Expanded(
                  child: q == null
                      ? const Center(child: Text('Đề thi không có câu hỏi.'))
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final isTablet = constraints.maxWidth >= 860;
                            final questionWidget = _QuestionPane(
                              session: _session,
                              total: _session.questions.length,
                            );
                            final passageWidget = group != null
                                ? _PassagePane(group: group)
                                : null;

                            if (isTablet && passageWidget != null) {
                              return Row(
                                children: [
                                  Expanded(child: passageWidget),
                                  const VerticalDivider(width: 1),
                                  Expanded(child: questionWidget),
                                ],
                              );
                            }

                            return ListView(
                              padding: const EdgeInsets.all(14),
                              children: [
                                if (passageWidget != null) ...[
                                  SizedBox(
                                    height: constraints.maxHeight * 0.36,
                                    child: Card(child: passageWidget),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                questionWidget,
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: q == null
              ? null
              : SafeArea(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      border: Border(top: BorderSide(color: cs.outlineVariant)),
                    ),
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _session.currentIndex > 0
                              ? _session.previousQuestion
                              : null,
                          icon: const Icon(Icons.chevron_left),
                          label: const Text('Trước'),
                        ),
                        const Spacer(),
                        Text(
                          '${_session.answeredCount}/${_session.questions.length}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed:
                              _session.currentIndex <
                                  _session.questions.length - 1
                              ? _session.nextQuestion
                              : null,
                          icon: const Icon(Icons.chevron_right),
                          label: const Text('Tiếp'),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _SaveStatusRow extends StatelessWidget {
  const _SaveStatusRow({required this.session});

  final ExamSessionController session;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (session.saveState) {
      SaveSyncState.saving => ('Đang lưu...', const Color(0xFF2563EB)),
      SaveSyncState.saved => ('Đã lưu tạm', const Color(0xFF059669)),
      SaveSyncState.error => (
        'Lỗi lưu (${session.unsyncedIds.length})',
        Theme.of(context).colorScheme.error,
      ),
      SaveSyncState.idle => (
        '${session.answeredCount}/${session.questions.length} đã chọn',
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    };
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: color),
          ),
        ),
        if (session.saveState == SaveSyncState.error)
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(0, 22),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: session.retryUnsynced,
            child: const Text('Thử lại', style: TextStyle(fontSize: 11)),
          ),
      ],
    );
  }
}

class _PassagePane extends StatelessWidget {
  const _PassagePane({required this.group});

  final QuestionGroup group;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  'Part ${group.part}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  'Nhóm ${group.groupCode}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            group.title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: cs.onSurfaceVariant,
            ),
          ),
          const Divider(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: SelectableText(
                group.passageContent,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionPane extends StatelessWidget {
  const _QuestionPane({required this.session, required this.total});

  final ExamSessionController session;
  final int total;

  @override
  Widget build(BuildContext context) {
    final q = session.currentQuestion!;
    final selected = session.selectedFor(q.id);
    final flagged = session.isFlagged(q.id);
    final cs = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Câu ${q.displayIndex}/$total',
                      style: TextStyle(
                        color: cs.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    'Part ${q.part} · #${q.questionNumber}',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    key: const Key('flag-question-btn'),
                    onPressed: () => session.toggleFlag(q.id),
                    icon: Icon(
                      flagged ? Icons.bookmark : Icons.bookmark_border,
                      size: 18,
                      color: flagged ? const Color(0xFFD97706) : null,
                    ),
                    label: Text(
                      flagged ? 'Đã đánh dấu' : 'Đánh dấu',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (selected != null)
                    TextButton.icon(
                      key: const Key('clear-answer-btn'),
                      onPressed: session.locked
                          ? null
                          : () => session.selectOption(q.id, null),
                      icon: const Icon(Icons.clear, size: 16),
                      label: const Text(
                        'Bỏ chọn',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            q.content,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          for (final opt in q.options) ...[
            InkWell(
              key: Key('option-${opt.key}'),
              borderRadius: BorderRadius.circular(14),
              onTap: session.locked
                  ? null
                  : () => session.selectOption(q.id, opt.key),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: selected == opt.key ? cs.primaryContainer : cs.surface,
                  border: Border.all(
                    color: selected == opt.key ? cs.primary : cs.outlineVariant,
                    width: selected == opt.key ? 2 : 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: selected == opt.key
                          ? cs.primary
                          : cs.surfaceContainerHighest,
                      foregroundColor: selected == opt.key
                          ? cs.onPrimary
                          : cs.onSurface,
                      child: Text(
                        opt.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          opt.text,
                          style: const TextStyle(fontSize: 14.5, height: 1.35),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (session.saveErrorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Cảnh báo lưu tạm: ${session.saveErrorMessage}',
                style: TextStyle(fontSize: 12, color: cs.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _PalettePanel extends StatelessWidget {
  const _PalettePanel({
    required this.session,
    required this.scrollController,
    required this.onPick,
  });

  final ExamSessionController session;
  final ScrollController scrollController;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final entries = session.filteredPaletteEntries;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phiếu câu hỏi (${session.answeredCount}/${session.questions.length})',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Tất cả'),
                selected: session.paletteFilter == QuestionPaletteFilter.all,
                onSelected: (_) =>
                    session.setPaletteFilter(QuestionPaletteFilter.all),
              ),
              ChoiceChip(
                label: Text('Chưa làm (${session.unansweredCount})'),
                selected:
                    session.paletteFilter == QuestionPaletteFilter.unanswered,
                onSelected: (_) =>
                    session.setPaletteFilter(QuestionPaletteFilter.unanswered),
              ),
              ChoiceChip(
                label: Text('Đánh dấu (${session.flaggedIds.length})'),
                selected:
                    session.paletteFilter == QuestionPaletteFilter.flagged,
                onSelected: (_) =>
                    session.setPaletteFilter(QuestionPaletteFilter.flagged),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text('Không có câu nào khớp bộ lọc.'))
                : GridView.builder(
                    controller: scrollController,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: entries.length,
                    itemBuilder: (_, i) {
                      final entry = entries[i];
                      final q = entry.value;
                      final idx = entry.key;
                      final isCurr = idx == session.currentIndex;
                      final isDone = session.selectedFor(q.id) != null;
                      final isFlag = session.isFlagged(q.id);
                      return InkWell(
                        onTap: () => onPick(idx),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: isCurr
                                ? cs.primary
                                : isDone
                                ? const Color(0xFF059669)
                                      .withValues(alpha: 0.16)
                                : cs.surface,
                            border: Border.all(
                              color: isFlag
                                  ? const Color(0xFFD97706)
                                  : isCurr
                                  ? cs.primary
                                  : isDone
                                  ? const Color(0xFF059669)
                                  : cs.outlineVariant,
                              width: isFlag ? 2 : 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${q.displayIndex}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isCurr ? cs.onPrimary : cs.onSurface,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CountBox extends StatelessWidget {
  const _CountBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
