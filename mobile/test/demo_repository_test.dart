import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:toeic_reading/src/core/clock.dart';
import 'package:toeic_reading/src/core/errors.dart';
import 'package:toeic_reading/src/core/scoring.dart';
import 'package:toeic_reading/src/core/storage.dart';
import 'package:toeic_reading/src/models/analytics.dart';
import 'package:toeic_reading/src/models/attempt.dart';
import 'package:toeic_reading/src/models/exam.dart';
import 'package:toeic_reading/src/models/user.dart';
import 'package:toeic_reading/src/repositories/api_exam_repository.dart';
import 'package:toeic_reading/src/repositories/demo_exam_repository.dart';
import 'package:toeic_reading/src/repositories/exam_repository.dart';
import 'package:toeic_reading/src/state/exam_session_controller.dart';

class _DelayedStorage implements KeyValueStorage {
  _DelayedStorage(this._inner);

  final KeyValueStorage _inner;
  Future<void> Function(String key, String value)? onWrite;

  @override
  Future<String?> read(String key) => _inner.read(key);

  @override
  Future<void> write(String key, String value) async {
    if (onWrite != null) {
      await onWrite!(key, value);
    }
    await _inner.write(key, value);
  }

  @override
  Future<void> delete(String key) => _inner.delete(key);
}

class _InterceptingExamRepository implements ExamRepository {
  _InterceptingExamRepository(this._inner);

  final ExamRepository _inner;
  Future<SaveAnswerResponse> Function(
    String attemptId,
    String questionId,
    String? selectedOption,
  )?
  onSaveAnswer;
  Future<SubmitAttemptResponse> Function(String attemptId)? onSubmitAttempt;
  Future<AttemptSession> Function(String attemptId)? onGetAttemptSession;

  int saveCalls = 0;
  int submitCalls = 0;

  @override
  bool get isDemo => _inner.isDemo;

  @override
  Future<SaveAnswerResponse> saveAnswer({
    required String attemptId,
    required String questionId,
    required String? selectedOption,
  }) {
    saveCalls++;
    if (onSaveAnswer != null) {
      return onSaveAnswer!(attemptId, questionId, selectedOption);
    }
    return _inner.saveAnswer(
      attemptId: attemptId,
      questionId: questionId,
      selectedOption: selectedOption,
    );
  }

  @override
  Future<SubmitAttemptResponse> submitAttempt(String attemptId) {
    submitCalls++;
    if (onSubmitAttempt != null) return onSubmitAttempt!(attemptId);
    return _inner.submitAttempt(attemptId);
  }

  @override
  Future<AttemptSession> getAttemptSession(String attemptId) {
    if (onGetAttemptSession != null) return onGetAttemptSession!(attemptId);
    return _inner.getAttemptSession(attemptId);
  }

  @override
  Future<void> deleteExam(String examId) => _inner.deleteExam(examId);

  @override
  Future<ExamAnalytics> getExamAnalytics(String examId) =>
      _inner.getExamAnalytics(examId);

  @override
  Future<AttemptResultDetail> getAttemptResult(String attemptId) =>
      _inner.getAttemptResult(attemptId);

  @override
  Future<ExamDetailAdmin> getExamDetailAdmin(String examId) =>
      _inner.getExamDetailAdmin(examId);

  @override
  Future<ImportExamResult> importDocx({
    required String filename,
    required Uint8List bytes,
    String? expectedPrefix,
  }) => _inner.importDocx(
    filename: filename,
    bytes: bytes,
    expectedPrefix: expectedPrefix,
  );

  @override
  Future<List<ExamSummary>> listAllExams() => _inner.listAllExams();

  @override
  Future<List<AttemptHistoryItem>> listMyAttempts() => _inner.listMyAttempts();

  @override
  Future<List<ExamSummary>> listPublishedExams() => _inner.listPublishedExams();

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) => _inner.login(email: email, password: password);

  @override
  Future<UserProfile> loginDemoRole({required bool asLecturer}) =>
      _inner.loginDemoRole(asLecturer: asLecturer);

  @override
  Future<void> logout() => _inner.logout();

  @override
  Future<ExamSummary> publishExam(String examId, {required bool isPublished}) =>
      _inner.publishExam(examId, isPublished: isPublished);

  @override
  Future<UserProfile?> restoreSession() => _inner.restoreSession();

  @override
  Future<AttemptSession> startExam(String examId) => _inner.startExam(examId);

  @override
  Future<ExamSummary> updateExam(
    String examId, {
    String? title,
    String? description,
    int? durationMinutes,
    bool? shuffleQuestions,
    bool? shuffleAnswers,
  }) => _inner.updateExam(
    examId,
    title: title,
    description: description,
    durationMinutes: durationMinutes,
    shuffleQuestions: shuffleQuestions,
    shuffleAnswers: shuffleAnswers,
  );

  @override
  Future<QuestionGroup> updateGroup(
    String examId,
    String groupId, {
    String? title,
    String? passageContent,
    bool? shuffleQuestions,
  }) => _inner.updateGroup(
    examId,
    groupId,
    title: title,
    passageContent: passageContent,
    shuffleQuestions: shuffleQuestions,
  );

  @override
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
  }) => _inner.updateQuestion(
    examId,
    questionId,
    content: content,
    optionA: optionA,
    optionB: optionB,
    optionC: optionC,
    optionD: optionD,
    correctOption: correctOption,
    hint: hint,
    shuffleQuestion: shuffleQuestion,
    shuffleAnswers: shuffleAnswers,
  );
}

Future<({DemoExamRepository repo, FakeClock clock, InMemoryStorage storage})>
setupDemo({bool asLecturer = false}) async {
  final storage = InMemoryStorage();
  final clock = FakeClock(DateTime.parse('2026-12-21T02:00:00Z'));
  final fixture = await File('assets/demo/toeic_test_10.json').readAsString();
  final repo = DemoExamRepository(
    storage: storage,
    clock: clock,
    random: Random(0),
    loadFixtureJson: () async => fixture,
  );
  await repo.loginDemoRole(asLecturer: asLecturer);
  return (repo: repo, clock: clock, storage: storage);
}

void main() {
  group('Scoring and formatting', () {
    test('matches backend linear TOEIC Reading conversion curve (5..495)', () {
      expect(estimateToeicReadingScore(0, 100), 5);
      expect(estimateToeicReadingScore(50, 100), 250);
      expect(estimateToeicReadingScore(75, 100), 370);
      expect(estimateToeicReadingScore(100, 100), 495);
      expect(estimateToeicReadingScore(0, 0), 5);
    });

    test('formats countdown cleanly', () {
      expect(formatCountdown(4500), '01:15:00');
      expect(formatCountdown(599), '09:59');
      expect(formatCountdown(0), '00:00');
      expect(formatCountdown(-5), '00:00');
    });
  });

  group('DemoExamRepository — baseline & D01-D09 regressions', () {
    test(
      'seed contains 100 unique questions, 19 groups, Part 30/16/54',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        final exams = await ctx.repo.listPublishedExams();
        expect(exams.length, 1);
        expect(
          [exams[0].part5Count, exams[0].part6Count, exams[0].part7Count],
          [30, 16, 54],
        );
        final detail = await ctx.repo.getExamDetailAdmin(exams[0].id);
        expect(detail.groups.length, 19);
        expect(detail.questions.map((q) => q.id).toSet().length, 100);
        expect(
          detail.questions.every(
            (q) => kCanonicalOptions.contains(q.correctOption),
          ),
          isTrue,
        );
      },
    );

    test(
      'starting twice resumes same attempt with stable shuffled order',
      () async {
        final ctx = await setupDemo();
        final first = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        final resumed = await ctx.repo.startExam(
          DemoExamRepository.seededExamId,
        );
        expect(first.id, resumed.id);
        expect(first.remainingSeconds, 4500);
        expect(
          first.questions.map((q) => q.id).toList(),
          resumed.questions.map((q) => q.id).toList(),
        );
        expect(
          first.questions.first.options.map((o) => o.key).toList(),
          resumed.questions.first.options.map((o) => o.key).toList(),
        );
      },
    );

    test('save, replace and clear keep counts consistent', () async {
      final ctx = await setupDemo();
      final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final qid = s.questions.first.id;
      expect(
        (await ctx.repo.saveAnswer(
          attemptId: s.id,
          questionId: qid,
          selectedOption: 'A',
        )).answeredCount,
        1,
      );
      expect(
        (await ctx.repo.saveAnswer(
          attemptId: s.id,
          questionId: qid,
          selectedOption: 'B',
        )).answeredCount,
        1,
      );
      expect(
        (await ctx.repo.getAttemptSession(s.id)).questions.first.selectedOption,
        'B',
      );
      final cleared = await ctx.repo.saveAnswer(
        attemptId: s.id,
        questionId: qid,
        selectedOption: null,
      );
      expect(cleared.answeredCount, 0);
      expect(cleared.unansweredCount, 100);
    });

    test(
      'grading uses canonical option keys after shuffling; perfect = 495',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        final detail = await ctx.repo.getExamDetailAdmin(
          DemoExamRepository.seededExamId,
        );
        await ctx.repo.loginDemoRole(asLecturer: false);
        final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        expect(
          s.questions.any((q) => q.options.any((o) => o.key != o.label)),
          isTrue,
        );
        for (final q in detail.questions) {
          await ctx.repo.saveAnswer(
            attemptId: s.id,
            questionId: q.id,
            selectedOption: q.correctOption,
          );
        }
        final res = await ctx.repo.submitAttempt(s.id);
        expect(
          [res.correctCount, res.wrongCount, res.skippedCount, res.toeicScore],
          [100, 0, 0, 495],
        );
      },
    );

    test('mixed correct/wrong/skipped keep consistent Part totals', () async {
      final ctx = await setupDemo(asLecturer: true);
      final detail = await ctx.repo.getExamDetailAdmin(
        DemoExamRepository.seededExamId,
      );
      await ctx.repo.loginDemoRole(asLecturer: false);
      final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      await ctx.repo.saveAnswer(
        attemptId: s.id,
        questionId: detail.questions[0].id,
        selectedOption: detail.questions[0].correctOption,
      );
      final wrong = kCanonicalOptions.firstWhere(
        (k) => k != detail.questions[1].correctOption,
      );
      await ctx.repo.saveAnswer(
        attemptId: s.id,
        questionId: detail.questions[1].id,
        selectedOption: wrong,
      );
      await ctx.repo.submitAttempt(s.id);
      final result = await ctx.repo.getAttemptResult(s.id);
      expect(
        [
          result.summary.correctCount,
          result.summary.wrongCount,
          result.summary.skippedCount,
        ],
        [1, 1, 98],
      );
      expect(
        result.partStats.values.fold<int>(0, (sum, p) => sum + p.total),
        100,
      );
      expect(result.partStats['Part 5']!.correct, 1);
      expect(result.partStats['Part 5']!.wrong, 1);
    });

    test(
      'blank submission scores 5 and repeated submit is idempotent',
      () async {
        final ctx = await setupDemo();
        final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        final first = await ctx.repo.submitAttempt(s.id);
        ctx.clock.advance(const Duration(seconds: 1));
        final second = await ctx.repo.submitAttempt(s.id);
        expect(first.submittedAt, second.submittedAt);
        expect(first.toeicScore, 5);
        expect(first.skippedCount, 100);
        await expectLater(
          ctx.repo.saveAnswer(
            attemptId: s.id,
            questionId: s.questions.first.id,
            selectedOption: 'A',
          ),
          throwsA(isA<AppException>()),
        );
      },
    );

    test(
      'D01: expired answer is rejected and finalizes attempt as expired',
      () async {
        final ctx = await setupDemo();
        final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        ctx.clock.advance(const Duration(minutes: 75));
        await expectLater(
          ctx.repo.saveAnswer(
            attemptId: s.id,
            questionId: s.questions.first.id,
            selectedOption: 'A',
          ),
          throwsA(isA<AppException>()),
        );
        expect((await ctx.repo.getAttemptSession(s.id)).status, 'expired');
      },
    );

    test('D02: question outside attempt is rejected', () async {
      final ctx = await setupDemo();
      final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      await expectLater(
        ctx.repo.saveAnswer(
          attemptId: s.id,
          questionId: 'unknown-question-id',
          selectedOption: 'A',
        ),
        throwsA(isA<NotFoundException>()),
      );
    });

    test(
      'D03: GET result before submit rejects and does NOT auto-submit',
      () async {
        final ctx = await setupDemo();
        final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        await expectLater(
          ctx.repo.getAttemptResult(s.id),
          throwsA(isA<AppException>()),
        );
        expect((await ctx.repo.getAttemptSession(s.id)).status, 'in_progress');
      },
    );

    test('D04: student cannot start unpublished exam', () async {
      final ctx = await setupDemo(asLecturer: true);
      await ctx.repo.publishExam(
        DemoExamRepository.seededExamId,
        isPublished: false,
      );
      await ctx.repo.loginDemoRole(asLecturer: false);
      expect(await ctx.repo.listPublishedExams(), isEmpty);
      await expectLater(
        ctx.repo.startExam(DemoExamRepository.seededExamId),
        throwsA(isA<NotFoundException>()),
      );
    });

    test(
      'D05: starting new attempt after timeout finalizes stale attempt',
      () async {
        final ctx = await setupDemo();
        final first = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        ctx.clock.advance(const Duration(milliseconds: 4500001));
        final second = await ctx.repo.startExam(
          DemoExamRepository.seededExamId,
        );
        expect(second.id, isNot(first.id));
        final history = await ctx.repo.listMyAttempts();
        expect(history.firstWhere((a) => a.id == first.id).status, 'expired');
      },
    );

    test(
      'D06: group shuffle preserves questions with shuffleQuestion=false',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        final detail = await ctx.repo.getExamDetailAdmin(
          DemoExamRepository.seededExamId,
        );
        final group = detail.groups.firstWhere((g) => g.part == 6);
        final groupQs = detail.questions
            .where((q) => q.groupId == group.id)
            .toList();
        await ctx.repo.updateGroup(
          detail.summary.id,
          group.id,
          shuffleQuestions: true,
        );
        await ctx.repo.updateQuestion(
          detail.summary.id,
          groupQs.first.id,
          shuffleQuestion: false,
        );
        await ctx.repo.loginDemoRole(asLecturer: false);
        final s = await ctx.repo.startExam(detail.summary.id);
        expect(
          s.questions.where((q) => q.groupId == group.id).first.id,
          groupQs.first.id,
        );
      },
    );

    test(
      'D07: deleting last exam keeps store empty on subsequent reads',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        await ctx.repo.deleteExam(DemoExamRepository.seededExamId);
        expect(await ctx.repo.listAllExams(), isEmpty);
      },
    );

    test('D08: another student cannot read or change owned attempt', () async {
      final ctx = await setupDemo();
      final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      await ctx.repo.setActiveUserForTest(
        const UserProfile(
          id: 'another-student-999',
          email: 'other@hutech.edu.vn',
          isActive: true,
          isSuperuser: false,
        ),
      );
      await expectLater(
        ctx.repo.getAttemptSession(s.id),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        ctx.repo.saveAnswer(
          attemptId: s.id,
          questionId: s.questions.first.id,
          selectedOption: 'A',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('D09: attempt IDs stay unique within the same millisecond', () async {
      final ctx = await setupDemo();
      final first = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      await ctx.repo.submitAttempt(first.id);
      final second = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      expect(second.id, isNot(first.id));
    });

    test(
      'demo simulated import marks isSimulated and rejects invalid name',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        await expectLater(
          ctx.repo.importDocx(filename: 'invalid.docx', bytes: Uint8List(4)),
          throwsA(isA<ImportValidationException>()),
        );
        final res = await ctx.repo.importDocx(
          filename: 'practice.docx',
          bytes: Uint8List(4),
        );
        expect(res.isSimulated, isTrue);
        expect(res.exam.isPublished, isFalse);
        expect(res.importedQuestions, 100);
      },
    );

    test(
      'analytics includes 3 seeded completed attempts & top 10 wrong',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        final a = await ctx.repo.getExamAnalytics(
          DemoExamRepository.seededExamId,
        );
        expect(a.totalAttempts, 3);
        expect(a.completedAttempts, 3);
        expect(a.inProgressAttempts, 0);
        expect(a.topWrongQuestions.length, 10);
      },
    );
  });

  group('ExamSessionController — lifecycle & ordered save', () {
    test('recalculates countdown on app resume and locks at expiry', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final ctrl = ExamSessionController(
        repository: ctx.repo,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl.load();
      expect(ctrl.remainingSeconds, 4500);

      await ctrl.selectOption(session.questions.first.id, 'C');
      expect(ctrl.selectedFor(session.questions.first.id), 'C');

      ctx.clock.advance(const Duration(minutes: 70));
      await ctrl.onAppResumed();
      expect(ctrl.remainingSeconds, 300);
      expect(ctrl.isCritical, isTrue);

      ctx.clock.advance(const Duration(minutes: 5));
      await ctrl.onAppResumed();
      expect(ctrl.locked, isTrue);
      expect(ctrl.finalResult, isNotNull);
      ctrl.dispose();
    });

    test('R1: saveAnswer returning expired does NOT deadlock and submits once', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final wrapper = _InterceptingExamRepository(ctx.repo)
        ..onSaveAnswer = (_, _, _) async {
          throw const AppException(
            'Đã hết thời gian làm bài. Hệ thống đã chốt bài và khóa lựa chọn.',
            statusCode: 400,
          );
        };

      final ctrl = ExamSessionController(
        repository: wrapper,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl.load();
      await ctrl
          .selectOption(session.questions.first.id, 'A')
          .timeout(const Duration(seconds: 2));

      expect(ctrl.locked, isTrue);
      expect(wrapper.submitCalls, 1);
      expect(ctrl.finalResult, isNotNull);
      ctrl.dispose();
    });

    test('R2: pending replace (A->B) and clear (B->null) survive relaunch once session loads and sync on retry', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final qid = session.questions.first.id;
      await ctx.repo.saveAnswer(
        attemptId: session.id,
        questionId: qid,
        selectedOption: 'A',
      );

      var offline = true;
      final wrapper = _InterceptingExamRepository(ctx.repo)
        ..onSaveAnswer = (attemptId, questionId, selectedOption) async {
          if (offline) {
            throw const NetworkException('Không có kết nối mạng');
          }
          return ctx.repo.saveAnswer(
            attemptId: attemptId,
            questionId: questionId,
            selectedOption: selectedOption,
          );
        };

      // Change A -> B while offline
      final ctrl1 = ExamSessionController(
        repository: wrapper,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl1.load();
      expect(ctrl1.selectedFor(qid), 'A');
      await ctrl1.selectOption(qid, 'B');
      expect(ctrl1.selectedFor(qid), 'B');
      expect(ctrl1.unsyncedIds, contains(qid));
      ctrl1.dispose();

      // Relaunch with new controller, still offline -> B must be preserved
      final ctrl2 = ExamSessionController(
        repository: wrapper,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl2.load();
      expect(ctrl2.selectedFor(qid), 'B');
      expect(ctrl2.unsyncedIds, contains(qid));

      // Reconnect and sync B
      offline = false;
      await ctrl2.retryUnsynced();
      expect(ctrl2.unsyncedIds, isEmpty);
      expect(
        (await ctx.repo.getAttemptSession(session.id))
            .questions
            .first
            .selectedOption,
        'B',
      );

      // Now clear B -> null while offline
      offline = true;
      await ctrl2.selectOption(qid, null);
      expect(ctrl2.selectedFor(qid), isNull);
      expect(ctrl2.unsyncedIds, contains(qid));
      ctrl2.dispose();

      // Relaunch -> null must be preserved (NOT overwritten by server's B)
      final ctrl3 = ExamSessionController(
        repository: wrapper,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl3.load();
      expect(ctrl3.selectedFor(qid), isNull);
      expect(ctrl3.unsyncedIds, contains(qid));

      // Reconnect and sync null
      offline = false;
      await ctrl3.retryUnsynced();
      expect(ctrl3.unsyncedIds, isEmpty);
      expect(
        (await ctx.repo.getAttemptSession(session.id))
            .questions
            .first
            .selectedOption,
        isNull,
      );
      ctrl3.dispose();
    });

    test(
      'R3: failed auto-submit on expiry keeps answers locked and allows retry',
      () async {
        final ctx = await setupDemo();
        final session = await ctx.repo.startExam(
          DemoExamRepository.seededExamId,
        );
        var failSubmit = true;
        final wrapper = _InterceptingExamRepository(ctx.repo)
          ..onSubmitAttempt = (attemptId) async {
            if (failSubmit) {
              throw const NetworkException('Mất mạng khi tự nộp bài');
            }
            return ctx.repo.submitAttempt(attemptId);
          };

        final ctrl = ExamSessionController(
          repository: wrapper,
          draftStorage: ctx.storage,
          userId: DemoExamRepository.demoStudent.id,
          attemptId: session.id,
          clock: ctx.clock,
        );
        await ctrl.load();

        ctx.clock.advance(const Duration(minutes: 75));
        await ctrl.onAppResumed();

        expect(ctrl.locked, isTrue);
        expect(ctrl.pendingExpireSubmit, isTrue);
        expect(ctrl.finalResult, isNull);
        expect(ctrl.errorMessage, isNotNull);

        // No new answers can be saved after lock
        final savesBefore = wrapper.saveCalls;
        await ctrl.selectOption(session.questions.first.id, 'A');
        expect(wrapper.saveCalls, savesBefore);

        // Reconnect and retry via onAppResumed
        failSubmit = false;
        await ctrl.onAppResumed();
        expect(ctrl.pendingExpireSubmit, isFalse);
        expect(ctrl.finalResult, isNotNull);
        expect(wrapper.submitCalls, 2);
        ctrl.dispose();
      },
    );

    test('R4: countdown uses server remainingSeconds instead of skewed device clock', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final wrapper = _InterceptingExamRepository(ctx.repo)
        ..onGetAttemptSession = (attemptId) async {
          final base = await ctx.repo.getAttemptSession(attemptId);
          return AttemptSession(
            id: base.id,
            examId: base.examId,
            examTitle: base.examTitle,
            durationMinutes: base.durationMinutes,
            status: base.status,
            startedAt: base.startedAt,
            // Even though expiresAt is in the past relative to skewed clock,
            // server reports 600s remaining.
            expiresAt: ctx.clock.nowUtc().subtract(const Duration(hours: 1)),
            remainingSeconds: 600,
            totalQuestions: base.totalQuestions,
            groups: base.groups,
            questions: base.questions,
          );
        };

      final ctrl = ExamSessionController(
        repository: wrapper,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl.load();

      expect(ctrl.locked, isFalse);
      expect(ctrl.remainingSeconds, 600);
      expect(wrapper.submitCalls, 0);
      ctrl.dispose();
    });

    test(
      'R6: editing question key after submit does not break historical result',
      () async {
        final ctx = await setupDemo(asLecturer: true);
        final detail = await ctx.repo.getExamDetailAdmin(
          DemoExamRepository.seededExamId,
        );
        final q0 = detail.questions.first;
        final originalKey = q0.correctOption;
        final alteredKey = kCanonicalOptions.firstWhere(
          (k) => k != originalKey,
        );

        await ctx.repo.loginDemoRole(asLecturer: false);
        final s = await ctx.repo.startExam(DemoExamRepository.seededExamId);
        await ctx.repo.saveAnswer(
          attemptId: s.id,
          questionId: q0.id,
          selectedOption: originalKey,
        );
        await ctx.repo.submitAttempt(s.id);

        // Lecturer changes the answer key on the exam
        await ctx.repo.loginDemoRole(asLecturer: true);
        await ctx.repo.updateQuestion(
          detail.summary.id,
          q0.id,
          correctOption: alteredKey,
        );

        // Student views historical result -> must still match snapshot
        await ctx.repo.loginDemoRole(asLecturer: false);
        final result = await ctx.repo.getAttemptResult(s.id);
        final reviewQ0 = result.questions.firstWhere((q) => q.id == q0.id);
        expect(result.summary.correctCount, 1);
        expect(reviewQ0.correctOption, originalKey);
        expect(reviewQ0.isCorrect, isTrue);
        expect(result.partStats['Part 5']!.correct, 1);
      },
    );

    test('C1: stale retry error for A does not overwrite newer pending B in memory or storage', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final qid = session.questions.first.id;
      final retryAStarted = Completer<void>();
      final retryACompleter = Completer<SaveAnswerResponse>();
      final saveBCompleter = Completer<SaveAnswerResponse>();
      var callIndex = 0;

      final wrapper = _InterceptingExamRepository(ctx.repo)
        ..onSaveAnswer = (attemptId, questionId, selectedOption) async {
          callIndex++;
          if (callIndex == 1) {
            // Initial A fails -> A pending rev 1
            throw const NetworkException('offline initial A');
          }
          if (callIndex == 2) {
            // Retry A rev 2 is actually in flight on the wire
            retryAStarted.complete();
            return retryACompleter.future;
          }
          // Save B rev 3 stays in flight
          return saveBCompleter.future;
        };

      final ctrl = ExamSessionController(
        repository: wrapper,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl.load();

      // 1. Select A -> fails, pending rev 1
      await ctrl.selectOption(qid, 'A');
      expect(ctrl.selectedFor(qid), 'A');
      expect(ctrl.unsyncedIds, contains(qid));

      // 2. Start retry of A (rev 2) and wait until it is in flight
      final retryFuture = ctrl.retryUnsynced();
      await retryAStarted.future;

      // 3. While retry A is in flight, user selects B (rev 3)
      final selectBFuture = ctrl.selectOption(qid, 'B');
      expect(ctrl.selectedFor(qid), 'B');

      // 4. Retry A fails late; B is still in flight
      retryACompleter.completeError(const NetworkException('stale A failed'));
      await retryFuture;

      // Pending draft on disk MUST still be B (rev 3), NOT A (rev 2)!
      final rawDraft = await ctx.storage.read(
        ExamSessionController.draftStorageKey(
          DemoExamRepository.demoStudent.id,
          session.id,
        ),
      );
      final decoded = jsonDecode(rawDraft!) as Map<String, dynamic>;
      final pending = decoded['pending'] as Map<String, dynamic>;
      final mut = pending[qid] as Map<String, dynamic>;
      expect(mut['value'], 'B');
      expect(mut['rev'], 3);
      expect(ctrl.selectedFor(qid), 'B');

      // Relaunching before B completes must restore B
      final relaunched = ExamSessionController(
        repository: ctx.repo,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await relaunched.load();
      expect(relaunched.selectedFor(qid), 'B');
      expect(relaunched.unsyncedIds, contains(qid));
      relaunched.dispose();

      // Finish B cleanly
      saveBCompleter.complete(
        await ctx.repo.saveAnswer(
          attemptId: session.id,
          questionId: qid,
          selectedOption: 'B',
        ),
      );
      await selectBFuture;
      expect(ctrl.selectedFor(qid), 'B');
      expect(ctrl.unsyncedIds, isEmpty);
      ctrl.dispose();
    });

    test('C2: delayed storage write for A cannot reorder saves or overwrite B on server', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final qid = session.questions.first.id;
      final writeGateA = Completer<void>();
      var writeCount = 0;
      final delayedStorage = _DelayedStorage(ctx.storage)
        ..onWrite = (_, _) async {
          writeCount++;
          if (writeCount == 1) {
            await writeGateA.future;
          }
        };

      final sentOrder = <String?>[];
      final wrapper = _InterceptingExamRepository(ctx.repo)
        ..onSaveAnswer = (attemptId, questionId, selectedOption) async {
          sentOrder.add(selectedOption);
          return ctx.repo.saveAnswer(
            attemptId: attemptId,
            questionId: questionId,
            selectedOption: selectedOption,
          );
        };

      final ctrl = ExamSessionController(
        repository: wrapper,
        draftStorage: delayedStorage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl.load();

      // Tap A (storage write delayed), then immediately tap B
      final tapA = ctrl.selectOption(qid, 'A');
      final tapB = ctrl.selectOption(qid, 'B');

      // Release delayed storage write for A
      writeGateA.complete();
      await Future.wait([tapA, tapB]);

      final serverOption = (await ctx.repo.getAttemptSession(session.id))
          .questions
          .first
          .selectedOption;
      expect(ctrl.selectedFor(qid), 'B');
      expect(serverOption, 'B');
      expect(ctrl.saveState, SaveSyncState.saved);
      expect(ctrl.unsyncedIds, isEmpty);
      // Superseded A must not land after B
      expect(sentOrder.last, 'B');
      ctrl.dispose();
    });

    test('C3: fully offline load surfaces error without deleting persisted pending draft', () async {
      final ctx = await setupDemo();
      final session = await ctx.repo.startExam(DemoExamRepository.seededExamId);
      final qid = session.questions.first.id;
      final draftKey = ExamSessionController.draftStorageKey(
        DemoExamRepository.demoStudent.id,
        session.id,
      );
      await ctx.storage.write(
        draftKey,
        jsonEncode({
          'version': 2,
          'pending': {
            qid: {'value': 'B', 'rev': 2},
          },
          'flags': <String>[],
          'current_index': 0,
        }),
      );

      final offlineRepo = _InterceptingExamRepository(ctx.repo)
        ..onGetAttemptSession = (_) async {
          throw const NetworkException('Không có kết nối mạng');
        };

      final ctrl = ExamSessionController(
        repository: offlineRepo,
        draftStorage: ctx.storage,
        userId: DemoExamRepository.demoStudent.id,
        attemptId: session.id,
        clock: ctx.clock,
      );
      await ctrl.load();

      expect(ctrl.session, isNull);
      expect(ctrl.errorMessage, isNotNull);
      // Draft on disk remains intact for recovery once online
      expect(await ctx.storage.read(draftKey), contains('"value":"B"'));
      ctrl.dispose();
    });
  });

  group('ApiExamRepository — real HTTP contract checks', () {
    test('login sends form-urlencoded and stores bearer token', () async {
      final tokenStore = InMemoryStorage();
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/v1/login/access-token') {
          expect(
            req.headers['content-type'],
            contains('application/x-www-form-urlencoded'),
          );
          expect(req.body, contains('username=user%40test.com'));
          return http.Response(
            jsonEncode({'access_token': 'jwt-123', 'token_type': 'bearer'}),
            200,
          );
        }
        if (req.url.path == '/api/v1/users/me') {
          expect(req.headers['Authorization'], 'Bearer jwt-123');
          return http.Response(
            jsonEncode({
              'id': 'u-1',
              'email': 'user@test.com',
              'full_name': 'Real User',
              'is_active': true,
              'is_superuser': false,
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ApiExamRepository(
        baseUrl: 'http://localhost:8000',
        tokenStorage: tokenStore,
        client: mockClient,
      );
      final user = await repo.login(email: 'user@test.com', password: 'secret');
      expect(user.email, 'user@test.com');
      expect(await tokenStore.read(ApiExamRepository.tokenKey), 'jwt-123');
    });

    test(
      'import 422 returns ImportValidationException without fallback',
      () async {
        final tokenStore = InMemoryStorage();
        await tokenStore.write(ApiExamRepository.tokenKey, 'jwt-admin');
        final mockClient = MockClient((req) async {
          expect(req.url.path, '/api/v1/exams/import');
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'message': 'Rollback 1 error',
                'errors': [
                  {'line': 12, 'tag': 'KEY', 'message': 'Invalid key'},
                ],
              }),
            ),
            422,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });
        final repo = ApiExamRepository(
          baseUrl: 'http://localhost:8000',
          tokenStorage: tokenStore,
          client: mockClient,
        );
        await expectLater(
          repo.importDocx(
            filename: 'bad.docx',
            bytes: Uint8List.fromList([1, 2]),
          ),
          throwsA(
            isA<ImportValidationException>()
                .having((e) => e.errors.length, 'errors.length', 1)
                .having((e) => e.errors.first.tag, 'tag', 'KEY'),
          ),
        );
      },
    );
  });
}
