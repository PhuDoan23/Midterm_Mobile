import 'exam.dart';

class StudentOption {
  const StudentOption({
    required this.key,
    required this.label,
    required this.text,
  });

  /// Canonical original key sent to backend (`A`/`B`/`C`/`D`).
  final String key;

  /// Visual display label after shuffling (`A`/`B`/`C`/`D`).
  final String label;

  final String text;

  factory StudentOption.fromJson(Map<String, dynamic> json) => StudentOption(
    key: json['key'] as String,
    label: json['label'] as String,
    text: json['text'] as String,
  );
}

class StudentQuestion {
  const StudentQuestion({
    required this.id,
    required this.part,
    required this.questionNumber,
    required this.displayIndex,
    required this.content,
    required this.options,
    this.groupId,
    this.selectedOption,
  });

  final String id;
  final String? groupId;
  final int part;
  final int questionNumber;
  final int displayIndex;
  final String content;
  final List<StudentOption> options;
  final String? selectedOption;

  factory StudentQuestion.fromJson(Map<String, dynamic> json) =>
      StudentQuestion(
        id: json['id'] as String,
        groupId: json['group_id'] as String?,
        part: (json['part'] as num).toInt(),
        questionNumber: (json['question_number'] as num).toInt(),
        displayIndex: (json['display_index'] as num).toInt(),
        content: json['content'] as String,
        options: (json['options'] as List<dynamic>)
            .map((e) => StudentOption.fromJson(e as Map<String, dynamic>))
            .toList(),
        selectedOption: json['selected_option'] as String?,
      );
}

class AttemptSession {
  const AttemptSession({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.durationMinutes,
    required this.status,
    required this.startedAt,
    required this.expiresAt,
    required this.remainingSeconds,
    required this.totalQuestions,
    required this.groups,
    required this.questions,
    this.submittedAt,
  });

  final String id;
  final String examId;
  final String examTitle;
  final int durationMinutes;
  final String status; // in_progress | submitted | expired
  final DateTime startedAt;
  final DateTime expiresAt;
  final int remainingSeconds;
  final DateTime? submittedAt;
  final int totalQuestions;
  final List<QuestionGroup> groups;
  final List<StudentQuestion> questions;

  bool get isInProgress => status == 'in_progress';

  factory AttemptSession.fromJson(Map<String, dynamic> json) => AttemptSession(
    id: json['id'] as String,
    examId: json['exam_id'] as String,
    examTitle: json['exam_title'] as String,
    durationMinutes: (json['duration_minutes'] as num).toInt(),
    status: json['status'] as String,
    startedAt: DateTime.parse(json['started_at'] as String),
    expiresAt: DateTime.parse(json['expires_at'] as String),
    remainingSeconds: (json['remaining_seconds'] as num).toInt(),
    submittedAt: json['submitted_at'] != null
        ? DateTime.parse(json['submitted_at'] as String)
        : null,
    totalQuestions: (json['total_questions'] as num).toInt(),
    groups: (json['groups'] as List<dynamic>)
        .map((e) => QuestionGroup.fromJson(e as Map<String, dynamic>))
        .toList(),
    questions: (json['questions'] as List<dynamic>)
        .map((e) => StudentQuestion.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class SaveAnswerResponse {
  const SaveAnswerResponse({
    required this.questionId,
    required this.selectedOption,
    required this.answeredCount,
    required this.unansweredCount,
    required this.savedAt,
  });

  final String questionId;
  final String? selectedOption;
  final int answeredCount;
  final int unansweredCount;
  final DateTime savedAt;

  factory SaveAnswerResponse.fromJson(Map<String, dynamic> json) =>
      SaveAnswerResponse(
        questionId: json['question_id'] as String,
        selectedOption: json['selected_option'] as String?,
        answeredCount: (json['answered_count'] as num).toInt(),
        unansweredCount: (json['unanswered_count'] as num).toInt(),
        savedAt: DateTime.parse(json['saved_at'] as String),
      );
}

class SubmitAttemptResponse {
  const SubmitAttemptResponse({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.status,
    required this.startedAt,
    required this.submittedAt,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
    required this.score,
    required this.toeicScore,
  });

  final String id;
  final String examId;
  final String examTitle;
  final String status;
  final DateTime startedAt;
  final DateTime submittedAt;
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final int skippedCount;
  final double score;
  final int toeicScore;

  factory SubmitAttemptResponse.fromJson(Map<String, dynamic> json) =>
      SubmitAttemptResponse(
        id: json['id'] as String,
        examId: json['exam_id'] as String,
        examTitle: json['exam_title'] as String,
        status: json['status'] as String,
        startedAt: DateTime.parse(json['started_at'] as String),
        submittedAt: DateTime.parse(json['submitted_at'] as String),
        totalQuestions: (json['total_questions'] as num).toInt(),
        correctCount: (json['correct_count'] as num).toInt(),
        wrongCount: (json['wrong_count'] as num).toInt(),
        skippedCount: (json['skipped_count'] as num).toInt(),
        score: (json['score'] as num).toDouble(),
        toeicScore: (json['toeic_score'] as num).toInt(),
      );
}

class ReviewQuestion {
  const ReviewQuestion({
    required this.id,
    required this.part,
    required this.questionNumber,
    required this.displayIndex,
    required this.content,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.correctOption,
    this.groupId,
    this.selectedOption,
    this.isCorrect,
    this.hint,
  });

  final String id;
  final String? groupId;
  final int part;
  final int questionNumber;
  final int displayIndex;
  final String content;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final String correctOption;
  final String? selectedOption;
  final bool? isCorrect;
  final String? hint;

  String optionByKey(String key) => switch (key) {
    'A' => optionA,
    'B' => optionB,
    'C' => optionC,
    'D' => optionD,
    _ => '',
  };

  factory ReviewQuestion.fromJson(Map<String, dynamic> json) => ReviewQuestion(
    id: json['id'] as String,
    groupId: json['group_id'] as String?,
    part: (json['part'] as num).toInt(),
    questionNumber: (json['question_number'] as num).toInt(),
    displayIndex: (json['display_index'] as num).toInt(),
    content: json['content'] as String,
    optionA: json['option_a'] as String,
    optionB: json['option_b'] as String,
    optionC: json['option_c'] as String,
    optionD: json['option_d'] as String,
    correctOption: json['correct_option'] as String,
    selectedOption: json['selected_option'] as String?,
    isCorrect: json['is_correct'] as bool?,
    hint: json['hint'] as String?,
  );
}

class PartResultStat {
  const PartResultStat({
    required this.correct,
    required this.wrong,
    required this.skipped,
    required this.total,
  });

  final int correct;
  final int wrong;
  final int skipped;
  final int total;

  double get accuracyPercent => total == 0 ? 0 : (correct / total) * 100;

  factory PartResultStat.fromJson(Map<String, dynamic> json) => PartResultStat(
    correct: (json['correct'] as num).toInt(),
    wrong: (json['wrong'] as num).toInt(),
    skipped: (json['skipped'] as num).toInt(),
    total: (json['total'] as num).toInt(),
  );
}

class AttemptResultDetail {
  const AttemptResultDetail({
    required this.summary,
    required this.partStats,
    required this.groups,
    required this.questions,
  });

  final SubmitAttemptResponse summary;
  final Map<String, PartResultStat> partStats;
  final List<QuestionGroup> groups;
  final List<ReviewQuestion> questions;

  factory AttemptResultDetail.fromJson(Map<String, dynamic> json) {
    final rawPartStats = (json['part_stats'] as Map<String, dynamic>?) ?? {};
    return AttemptResultDetail(
      summary: SubmitAttemptResponse.fromJson(json),
      partStats: rawPartStats.map(
        (k, v) =>
            MapEntry(k, PartResultStat.fromJson(v as Map<String, dynamic>)),
      ),
      groups: (json['groups'] as List<dynamic>)
          .map((e) => QuestionGroup.fromJson(e as Map<String, dynamic>))
          .toList(),
      questions: (json['questions'] as List<dynamic>)
          .map((e) => ReviewQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AttemptHistoryItem {
  const AttemptHistoryItem({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.status,
    required this.startedAt,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
    required this.score,
    required this.toeicScore,
    this.submittedAt,
  });

  final String id;
  final String examId;
  final String examTitle;
  final String status;
  final DateTime startedAt;
  final DateTime? submittedAt;
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final int skippedCount;
  final double score;
  final int toeicScore;

  bool get isInProgress => status == 'in_progress';

  factory AttemptHistoryItem.fromJson(Map<String, dynamic> json) =>
      AttemptHistoryItem(
        id: json['id'] as String,
        examId: json['exam_id'] as String,
        examTitle: json['exam_title'] as String,
        status: json['status'] as String,
        startedAt: DateTime.parse(json['started_at'] as String),
        submittedAt: json['submitted_at'] != null
            ? DateTime.parse(json['submitted_at'] as String)
            : null,
        totalQuestions: (json['total_questions'] as num).toInt(),
        correctCount: (json['correct_count'] as num).toInt(),
        wrongCount: (json['wrong_count'] as num).toInt(),
        skippedCount: (json['skipped_count'] as num).toInt(),
        score: (json['score'] as num).toDouble(),
        toeicScore: (json['toeic_score'] as num).toInt(),
      );
}
