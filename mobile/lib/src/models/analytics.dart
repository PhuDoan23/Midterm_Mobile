class TopWrongQuestion {
  const TopWrongQuestion({
    required this.questionId,
    required this.questionNumber,
    required this.part,
    required this.content,
    required this.correctOption,
    required this.wrongCount,
    required this.answeredCount,
    required this.wrongRate,
  });

  final String questionId;
  final int questionNumber;
  final int part;
  final String content;
  final String correctOption;
  final int wrongCount;
  final int answeredCount;
  final double wrongRate;

  factory TopWrongQuestion.fromJson(Map<String, dynamic> json) =>
      TopWrongQuestion(
        questionId: json['question_id'] as String,
        questionNumber: (json['question_number'] as num).toInt(),
        part: (json['part'] as num).toInt(),
        content: json['content'] as String,
        correctOption: json['correct_option'] as String,
        wrongCount: (json['wrong_count'] as num).toInt(),
        answeredCount: (json['answered_count'] as num).toInt(),
        wrongRate: (json['wrong_rate'] as num).toDouble(),
      );
}

class RecentAttemptStat {
  const RecentAttemptStat({
    required this.attemptId,
    required this.studentEmail,
    required this.status,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
    required this.score,
    required this.toeicScore,
    this.studentName,
    this.submittedAt,
  });

  final String attemptId;
  final String studentEmail;
  final String? studentName;
  final String status;
  final int correctCount;
  final int wrongCount;
  final int skippedCount;
  final double score;
  final int toeicScore;
  final DateTime? submittedAt;

  factory RecentAttemptStat.fromJson(Map<String, dynamic> json) =>
      RecentAttemptStat(
        attemptId: json['attempt_id'] as String,
        studentEmail: json['student_email'] as String,
        studentName: json['student_name'] as String?,
        status: json['status'] as String,
        correctCount: (json['correct_count'] as num).toInt(),
        wrongCount: (json['wrong_count'] as num).toInt(),
        skippedCount: (json['skipped_count'] as num).toInt(),
        score: (json['score'] as num).toDouble(),
        toeicScore: (json['toeic_score'] as num).toInt(),
        submittedAt: json['submitted_at'] != null
            ? DateTime.parse(json['submitted_at'] as String)
            : null,
      );
}

class ExamAnalytics {
  const ExamAnalytics({
    required this.examId,
    required this.examTitle,
    required this.isPublished,
    required this.questionCount,
    required this.totalAttempts,
    required this.completedAttempts,
    required this.inProgressAttempts,
    required this.averageScore,
    required this.averageToeicScore,
    required this.highestScore,
    required this.lowestScore,
    required this.partAccuracy,
    required this.topWrongQuestions,
    required this.recentAttempts,
  });

  final String examId;
  final String examTitle;
  final bool isPublished;
  final int questionCount;
  final int totalAttempts;
  final int completedAttempts;
  final int inProgressAttempts;
  final double averageScore;
  final double averageToeicScore;
  final double highestScore;
  final double lowestScore;
  final Map<String, double> partAccuracy;
  final List<TopWrongQuestion> topWrongQuestions;
  final List<RecentAttemptStat> recentAttempts;

  factory ExamAnalytics.fromJson(Map<String, dynamic> json) {
    final rawPartAcc = (json['part_accuracy'] as Map<String, dynamic>?) ?? {};
    return ExamAnalytics(
      examId: json['exam_id'] as String,
      examTitle: json['exam_title'] as String,
      isPublished: (json['is_published'] as bool?) ?? false,
      questionCount: (json['question_count'] as num).toInt(),
      totalAttempts: (json['total_attempts'] as num).toInt(),
      completedAttempts: (json['completed_attempts'] as num).toInt(),
      inProgressAttempts: (json['in_progress_attempts'] as num).toInt(),
      averageScore: (json['average_score'] as num).toDouble(),
      averageToeicScore: (json['average_toeic_score'] as num).toDouble(),
      highestScore: (json['highest_score'] as num).toDouble(),
      lowestScore: (json['lowest_score'] as num).toDouble(),
      partAccuracy: rawPartAcc.map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      ),
      topWrongQuestions: (json['top_wrong_questions'] as List<dynamic>)
          .map((e) => TopWrongQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentAttempts: (json['recent_attempts'] as List<dynamic>)
          .map((e) => RecentAttemptStat.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
