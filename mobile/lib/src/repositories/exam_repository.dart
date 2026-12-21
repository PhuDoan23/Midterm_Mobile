import 'dart:typed_data';

import '../models/analytics.dart';
import '../models/attempt.dart';
import '../models/exam.dart';
import '../models/user.dart';

abstract interface class ExamRepository {
  bool get isDemo;

  // Auth
  Future<UserProfile?> restoreSession();
  Future<UserProfile> login({required String email, required String password});
  Future<UserProfile> loginDemoRole({required bool asLecturer});
  Future<void> logout();

  // Student
  Future<List<ExamSummary>> listPublishedExams();
  Future<List<AttemptHistoryItem>> listMyAttempts();
  Future<AttemptSession> startExam(String examId);
  Future<AttemptSession> getAttemptSession(String attemptId);
  Future<SaveAnswerResponse> saveAnswer({
    required String attemptId,
    required String questionId,
    required String? selectedOption,
  });
  Future<SubmitAttemptResponse> submitAttempt(String attemptId);
  Future<AttemptResultDetail> getAttemptResult(String attemptId);

  // Lecturer
  Future<List<ExamSummary>> listAllExams();
  Future<ImportExamResult> importDocx({
    required String filename,
    required Uint8List bytes,
    String? expectedPrefix,
  });
  Future<ExamDetailAdmin> getExamDetailAdmin(String examId);
  Future<ExamSummary> updateExam(
    String examId, {
    String? title,
    String? description,
    int? durationMinutes,
    bool? shuffleQuestions,
    bool? shuffleAnswers,
  });
  Future<ExamSummary> publishExam(String examId, {required bool isPublished});
  Future<QuestionGroup> updateGroup(
    String examId,
    String groupId, {
    String? title,
    String? passageContent,
    bool? shuffleQuestions,
  });
  Future<QuestionAdmin> updateQuestion(
    String examId,
    String questionId, {
    String? content,
    String? optionA,
    String? optionB,
    String? optionC,
    String? optionD,
    String? correctOption,
    String? hint,
    bool? shuffleQuestion,
    bool? shuffleAnswers,
  });
  Future<void> deleteExam(String examId);
  Future<ExamAnalytics> getExamAnalytics(String examId);
}
