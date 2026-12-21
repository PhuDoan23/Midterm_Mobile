import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../core/clock.dart';
import '../core/errors.dart';
import '../core/id_generator.dart';
import '../core/scoring.dart';
import '../core/storage.dart';
import '../models/analytics.dart';
import '../models/attempt.dart';
import '../models/exam.dart';
import '../models/user.dart';
import 'exam_repository.dart';

/// Offline repository backed by local fixture JSON + KeyValueStorage.
/// Explicitly fixes ALL 9 baseline defects (D01-D09) identified in the audit.
class DemoExamRepository implements ExamRepository {
  DemoExamRepository({
    required this._storage,
    Clock? clock,
    Random? random,
    Future<String> Function()? loadFixtureJson,
  }) : _clock = clock ?? const SystemClock(),
       _random = random ?? Random(),
       _idGen = IdGenerator(clock: clock, random: random),
       _loadFixtureJson =
           loadFixtureJson ??
           (() => rootBundle.loadString('assets/demo/toeic_test_10.json'));

  static const String storeKey = 'toeic_flutter_demo_db_v1';
  static const String activeUserKey = 'toeic_flutter_demo_user_v1';
  static const String seededExamId = 'exam-test-10';

  static const UserProfile demoLecturer = UserProfile(
    id: 'demo-lecturer-001',
    email: 'admin@hutech.edu.vn',
    fullName: 'Giảng viên (Demo)',
    isActive: true,
    isSuperuser: true,
  );

  static const UserProfile demoStudent = UserProfile(
    id: 'demo-student-001',
    email: 'student@hutech.edu.vn',
    fullName: 'Nguyễn Văn Sinh Viên',
    isActive: true,
    isSuperuser: false,
  );

  final KeyValueStorage _storage;
  final Clock _clock;
  final Random _random;
  final IdGenerator _idGen;
  final Future<String> Function() _loadFixtureJson;

  UserProfile? _currentUser;

  @override
  bool get isDemo => true;

  UserProfile get _requireUser {
    final user = _currentUser;
    if (user == null) {
      throw const AuthException(
        'Vui lòng đăng nhập trước khi thực hiện thao tác này.',
        statusCode: 401,
      );
    }
    return user;
  }

  void _requireLecturer() {
    final user = _requireUser;
    if (!user.isSuperuser) {
      throw const AuthException(
        'Tài khoản học viên không có quyền giảng viên.',
        statusCode: 403,
      );
    }
  }

  void _checkAttemptAccess(_StoredAttempt attempt) {
    final user = _requireUser;
    // D08 fix: block reading or modifying another user's attempt.
    if (attempt.userId != user.id && !user.isSuperuser) {
      throw const AuthException(
        'Bạn không có quyền truy cập lượt làm bài của người khác.',
        statusCode: 403,
      );
    }
  }

  // -------------------- Auth --------------------

  @override
  Future<UserProfile?> restoreSession() async {
    final raw = await _storage.read(activeUserKey);
    if (raw == null || raw.isEmpty) {
      _currentUser = null;
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _currentUser = UserProfile.fromJson(decoded);
      return _currentUser;
    } catch (_) {
      await _storage.delete(activeUserKey);
      _currentUser = null;
      return null;
    }
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.trim().isEmpty) {
      throw const AppException(
        'Vui lòng nhập email và mật khẩu.',
        statusCode: 422,
      );
    }
    // Demo mode explicitly creates a deterministic student profile unless
    // role button is chosen; never infer superuser role from email in production.
    final user = UserProfile(
      id: 'demo-user-${cleanEmail.toLowerCase().hashCode.abs()}',
      email: cleanEmail,
      fullName: 'Học viên Demo',
      isActive: true,
      isSuperuser: false,
      createdAt: _clock.nowUtc(),
    );
    await _persistUser(user);
    return user;
  }

  @override
  Future<UserProfile> loginDemoRole({required bool asLecturer}) async {
    final user = asLecturer ? demoLecturer : demoStudent;
    await _persistUser(user);
    return user;
  }

  Future<void> _persistUser(UserProfile user) async {
    _currentUser = user;
    await _storage.write(activeUserKey, jsonEncode(user.toJson()));
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await _storage.delete(activeUserKey);
  }

  // Test helper to switch user cleanly inside unit tests.
  Future<void> setActiveUserForTest(UserProfile user) => _persistUser(user);

  // -------------------- DB Persistence --------------------

  Future<_DemoDb> _loadDb() async {
    final raw = await _storage.read(storeKey);
    // D07 fix: if storeKey exists (even with exams: []), NEVER re-seed!
    if (raw != null) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return _DemoDb.fromJson(decoded);
    }
    final seeded = await _seedInitialDb();
    await _saveDb(seeded);
    return seeded;
  }

  Future<void> _saveDb(_DemoDb db) =>
      _storage.write(storeKey, jsonEncode(db.toJson()));

  Future<_DemoDb> _seedInitialDb() async {
    final fixtureStr = await _loadFixtureJson();
    final raw = jsonDecode(fixtureStr) as Map<String, dynamic>;
    final meta = raw['meta'] as Map<String, dynamic>;
    final part5Raw = raw['part5'] as List<dynamic>;
    final groupsRaw = raw['groups'] as List<dynamic>;
    final now = _clock.nowUtc();

    final groups = <QuestionGroup>[];
    final questions = <QuestionAdmin>[];
    var orderIdx = 0;

    for (final item in part5Raw) {
      final q = item as Map<String, dynamic>;
      final opts = q['options'] as Map<String, dynamic>;
      questions.add(
        QuestionAdmin(
          id: 'q-${q['number']}',
          examId: seededExamId,
          part: 5,
          questionNumber: (q['number'] as num).toInt(),
          content: q['text'] as String,
          optionA: opts['A'] as String,
          optionB: opts['B'] as String,
          optionC: opts['C'] as String,
          optionD: opts['D'] as String,
          correctOption: q['answer'] as String,
          hint: q['hint'] as String?,
          shuffleQuestion: (q['shuffle_q'] as bool?) ?? true,
          shuffleAnswers: (q['shuffle_a'] as bool?) ?? true,
          orderIndex: orderIdx++,
        ),
      );
    }

    for (var gIdx = 0; gIdx < groupsRaw.length; gIdx++) {
      final g = groupsRaw[gIdx] as Map<String, dynamic>;
      final code = g['group_code'] as String;
      final gid = 'grp-$code';
      groups.add(
        QuestionGroup(
          id: gid,
          examId: seededExamId,
          part: (g['part'] as num).toInt(),
          groupCode: code,
          title: g['title'] as String,
          passageContent: g['passage'] as String,
          orderIndex: gIdx,
          shuffleQuestions: (g['shuffle_q'] as bool?) ?? false,
        ),
      );
      for (final item in g['questions'] as List<dynamic>) {
        final q = item as Map<String, dynamic>;
        final opts = q['options'] as Map<String, dynamic>;
        questions.add(
          QuestionAdmin(
            id: 'q-${q['number']}',
            examId: seededExamId,
            groupId: gid,
            part: (g['part'] as num).toInt(),
            questionNumber: (q['number'] as num).toInt(),
            content: q['text'] as String,
            optionA: opts['A'] as String,
            optionB: opts['B'] as String,
            optionC: opts['C'] as String,
            optionD: opts['D'] as String,
            correctOption: q['answer'] as String,
            hint: q['hint'] as String?,
            shuffleQuestion: (q['shuffle_q'] as bool?) ?? false,
            shuffleAnswers: (q['shuffle_a'] as bool?) ?? true,
            orderIndex: orderIdx++,
          ),
        );
      }
    }

    final summary = ExamSummary(
      id: seededExamId,
      title: meta['title'] as String,
      description: meta['description'] as String?,
      durationMinutes: (meta['duration_minutes'] as num).toInt(),
      tagPrefix: '2386400700',
      shuffleQuestions: (meta['shuffle_questions'] as bool?) ?? true,
      shuffleAnswers: (meta['shuffle_answers'] as bool?) ?? true,
      isPublished: true,
      publishedAt: now,
      sourceFilename: 'TOEIC_Reading_Test10_2386400700.docx',
      questionCount: questions.length,
      groupCount: groups.length,
      part5Count: questions.where((q) => q.part == 5).length,
      part6Count: questions.where((q) => q.part == 6).length,
      part7Count: questions.where((q) => q.part == 7).length,
      attemptCount: 3,
      createdAt: now,
      updatedAt: now,
    );

    final exam = ExamDetailAdmin(
      summary: summary,
      groups: groups,
      questions: questions,
    );

    // Seed 3 historical attempts so analytics is populated immediately.
    final seedDefs = [
      (
        id: 'seed-s1',
        email: 'tranminh@hutech.edu.vn',
        name: 'Trần Minh Khoa',
        skip: <int>{195, 198},
        wrong: <int>{
          103,
          107,
          111,
          119,
          121,
          125,
          128,
          130,
          132,
          136,
          140,
          145,
          158,
          163,
          167,
          174,
          184,
          190,
          193,
          199,
        },
        offsetHours: 8,
      ),
      (
        id: 'seed-s2',
        email: 'lelananh@hutech.edu.vn',
        name: 'Lê Lan Anh',
        skip: <int>{200},
        wrong: <int>{
          119,
          125,
          128,
          130,
          136,
          145,
          163,
          167,
          184,
          190,
          193,
          195,
          199,
        },
        offsetHours: 5,
      ),
      (
        id: 'seed-s3',
        email: 'phamgiabao@hutech.edu.vn',
        name: 'Phạm Gia Bảo',
        skip: <int>{196, 197, 198, 199, 200},
        wrong: <int>{
          104,
          106,
          107,
          110,
          111,
          114,
          118,
          119,
          121,
          124,
          125,
          128,
          129,
          130,
          132,
          136,
          138,
          140,
          142,
          144,
          145,
          154,
          158,
          160,
          163,
          167,
          170,
          174,
          184,
          190,
        },
        offsetHours: 2,
      ),
    ];

    final attempts = <_StoredAttempt>[];
    for (final def in seedDefs) {
      final ts = now.subtract(Duration(hours: def.offsetHours));
      final answers = <String, String?>{};
      var correct = 0;
      var wrong = 0;
      var skipped = 0;
      for (final q in questions) {
        if (def.skip.contains(q.questionNumber)) {
          answers[q.id] = null;
          skipped++;
        } else if (def.wrong.contains(q.questionNumber)) {
          answers[q.id] = kCanonicalOptions.firstWhere(
            (opt) => opt != q.correctOption,
          );
          wrong++;
        } else {
          answers[q.id] = q.correctOption;
          correct++;
        }
      }
      attempts.add(
        _StoredAttempt(
          id: 'attempt-${def.id}',
          examId: seededExamId,
          userId: def.id,
          studentEmail: def.email,
          studentName: def.name,
          status: 'submitted',
          startedAt: ts.subtract(const Duration(minutes: 62)),
          expiresAt: ts.add(const Duration(minutes: 13)),
          submittedAt: ts,
          totalQuestions: questions.length,
          correctCount: correct,
          wrongCount: wrong,
          skippedCount: skipped,
          score: _roundScore(correct, questions.length),
          toeicScore: estimateToeicReadingScore(correct, questions.length),
          questionOrder: questions.map((q) => q.id).toList(),
          optionOrder: {
            for (final q in questions)
              q.id: List<String>.from(kCanonicalOptions),
          },
          answers: answers,
          examTitleSnapshot: summary.title,
          groupsSnapshot: List<QuestionGroup>.from(groups),
          questionsSnapshot: List<QuestionAdmin>.from(questions),
        ),
      );
    }

    return _DemoDb(exams: [exam], attempts: attempts);
  }

  double _roundScore(int correct, int total) {
    if (total <= 0) return 0;
    return double.parse(((correct / total) * 100).toStringAsFixed(2));
  }

  List<T> _shufflePreservingPinned<T>(
    List<T> items,
    bool Function(T item) canMove,
  ) {
    final movable = items.where(canMove).toList();
    for (var i = movable.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = movable[i];
      movable[i] = movable[j];
      movable[j] = tmp;
    }
    var mIdx = 0;
    return [for (final item in items) canMove(item) ? movable[mIdx++] : item];
  }

  ExamSummary _toSummary(_DemoDb db, ExamDetailAdmin exam) {
    final attemptsCount = db.attempts
        .where((a) => a.examId == exam.summary.id)
        .length;
    return ExamSummary(
      id: exam.summary.id,
      title: exam.summary.title,
      description: exam.summary.description,
      durationMinutes: exam.summary.durationMinutes,
      tagPrefix: exam.summary.tagPrefix,
      shuffleQuestions: exam.summary.shuffleQuestions,
      shuffleAnswers: exam.summary.shuffleAnswers,
      isPublished: exam.summary.isPublished,
      publishedAt: exam.summary.publishedAt,
      sourceFilename: exam.summary.sourceFilename,
      questionCount: exam.questions.length,
      groupCount: exam.groups.length,
      part5Count: exam.questions.where((q) => q.part == 5).length,
      part6Count: exam.questions.where((q) => q.part == 6).length,
      part7Count: exam.questions.where((q) => q.part == 7).length,
      attemptCount: attemptsCount,
      createdAt: exam.summary.createdAt,
      updatedAt: exam.summary.updatedAt,
    );
  }

  void _gradeAttempt(
    _DemoDb db,
    _StoredAttempt attempt, {
    required String status,
  }) {
    final exam = db.exams.firstWhere((e) => e.summary.id == attempt.examId);
    final questions = attempt.questionsSnapshot ?? exam.questions;
    var correct = 0;
    var wrong = 0;
    var skipped = 0;
    for (final q in questions) {
      final selected = attempt.answers[q.id];
      if (selected == null || selected.isEmpty) {
        skipped++;
      } else if (selected == q.correctOption) {
        correct++;
      } else {
        wrong++;
      }
    }
    final total = questions.length;
    attempt.status = status;
    attempt.submittedAt = _clock.nowUtc();
    attempt.totalQuestions = total;
    attempt.correctCount = correct;
    attempt.wrongCount = wrong;
    attempt.skippedCount = skipped;
    attempt.score = _roundScore(correct, total);
    attempt.toeicScore = estimateToeicReadingScore(correct, total);
  }

  AttemptSession _toSession(ExamDetailAdmin exam, _StoredAttempt attempt) {
    final questions = attempt.questionsSnapshot ?? exam.questions;
    final groups = attempt.groupsSnapshot ?? exam.groups;
    final qMap = {for (final q in questions) q.id: q};
    final studentQuestions = <StudentQuestion>[];
    for (var i = 0; i < attempt.questionOrder.length; i++) {
      final qid = attempt.questionOrder[i];
      final q = qMap[qid];
      if (q == null) continue;
      final order = attempt.optionOrder[qid] ?? kCanonicalOptions;
      final options = <StudentOption>[
        for (var oIdx = 0; oIdx < order.length; oIdx++)
          StudentOption(
            key: order[oIdx],
            label: kCanonicalOptions[oIdx],
            text: q.optionByKey(order[oIdx]),
          ),
      ];
      studentQuestions.add(
        StudentQuestion(
          id: q.id,
          groupId: q.groupId,
          part: q.part,
          questionNumber: q.questionNumber,
          displayIndex: i + 1,
          content: q.content,
          options: options,
          selectedOption: attempt.answers[q.id],
        ),
      );
    }

    final remaining = attempt.status == 'in_progress'
        ? max(0, attempt.expiresAt.difference(_clock.nowUtc()).inSeconds)
        : 0;

    return AttemptSession(
      id: attempt.id,
      examId: exam.summary.id,
      examTitle: attempt.examTitleSnapshot ?? exam.summary.title,
      durationMinutes: exam.summary.durationMinutes,
      status: attempt.status,
      startedAt: attempt.startedAt,
      expiresAt: attempt.expiresAt,
      remainingSeconds: remaining,
      submittedAt: attempt.submittedAt,
      totalQuestions: studentQuestions.length,
      groups: groups,
      questions: studentQuestions,
    );
  }

  // -------------------- Student Endpoints --------------------

  @override
  Future<List<ExamSummary>> listPublishedExams() async {
    _requireUser;
    final db = await _loadDb();
    return db.exams
        .where((e) => e.summary.isPublished)
        .map((e) => _toSummary(db, e))
        .toList();
  }

  @override
  Future<List<AttemptHistoryItem>> listMyAttempts() async {
    final user = _requireUser;
    final db = await _loadDb();
    final examTitles = {
      for (final e in db.exams) e.summary.id: e.summary.title,
    };
    final items =
        db.attempts
            .where((a) => a.userId == user.id || user.isSuperuser)
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return items
        .map(
          (a) => AttemptHistoryItem(
            id: a.id,
            examId: a.examId,
            examTitle:
                a.examTitleSnapshot ?? examTitles[a.examId] ?? 'Đề thi đã xóa',
            status: a.status,
            startedAt: a.startedAt,
            submittedAt: a.submittedAt,
            totalQuestions: a.totalQuestions,
            correctCount: a.correctCount,
            wrongCount: a.wrongCount,
            skippedCount: a.skippedCount,
            score: a.score,
            toeicScore: a.toeicScore,
          ),
        )
        .toList();
  }

  @override
  Future<AttemptSession> startExam(String examId) async {
    final user = _requireUser;
    final db = await _loadDb();
    final exam = db.exams.where((e) => e.summary.id == examId).firstOrNull;
    // D04 fix: students cannot start unpublished exams even by direct ID.
    if (exam == null || (!exam.summary.isPublished && !user.isSuperuser)) {
      throw const NotFoundException(
        'Không tìm thấy đề thi hoặc đề thi chưa được xuất bản.',
      );
    }

    final now = _clock.nowUtc();
    var dbDirty = false;
    // D05 fix: finalize any stale expired in_progress attempts before starting new.
    final activeAttempts = db.attempts
        .where(
          (a) =>
              a.examId == examId &&
              a.userId == user.id &&
              a.status == 'in_progress',
        )
        .toList();

    for (final existing in activeAttempts) {
      if (!now.isBefore(existing.expiresAt)) {
        _gradeAttempt(db, existing, status: 'expired');
        dbDirty = true;
      } else {
        if (dbDirty) await _saveDb(db);
        return _toSession(exam, existing);
      }
    }

    if (exam.questions.isEmpty) {
      throw const AppException('Đề thi chưa có câu hỏi nào.', statusCode: 400);
    }

    // D06 fix: pin every question with shuffleQuestion == false in its original slot.
    var part5 = exam.questions.where((q) => q.part == 5).toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    if (exam.summary.shuffleQuestions) {
      part5 = _shufflePreservingPinned(part5, (q) => q.shuffleQuestion);
    }

    final ordered = <QuestionAdmin>[...part5];
    for (final part in [6, 7]) {
      var partGroups = exam.groups.where((g) => g.part == part).toList()
        ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
      if (exam.summary.shuffleQuestions && part == 7) {
        partGroups = _shufflePreservingPinned(partGroups, (_) => true);
      }
      for (final g in partGroups) {
        var groupQs = exam.questions.where((q) => q.groupId == g.id).toList()
          ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
        if (g.shuffleQuestions) {
          groupQs = _shufflePreservingPinned(groupQs, (q) => q.shuffleQuestion);
        }
        ordered.addAll(groupQs);
      }
    }

    final optionOrder = <String, List<String>>{};
    for (final q in exam.questions) {
      optionOrder[q.id] = (exam.summary.shuffleAnswers && q.shuffleAnswers)
          ? _shufflePreservingPinned(
              List<String>.from(kCanonicalOptions),
              (_) => true,
            )
          : List<String>.from(kCanonicalOptions);
    }

    // D09 fix: IdGenerator guarantees uniqueness even inside the same millisecond.
    final attempt = _StoredAttempt(
      id: _idGen.nextId('attempt'),
      examId: exam.summary.id,
      userId: user.id,
      studentEmail: user.email,
      studentName: user.fullName,
      status: 'in_progress',
      startedAt: now,
      expiresAt: now.add(Duration(minutes: exam.summary.durationMinutes)),
      totalQuestions: ordered.length,
      correctCount: 0,
      wrongCount: 0,
      skippedCount: ordered.length,
      score: 0,
      toeicScore: 5,
      questionOrder: ordered.map((q) => q.id).toList(),
      optionOrder: optionOrder,
      answers: {},
      examTitleSnapshot: exam.summary.title,
      groupsSnapshot: List<QuestionGroup>.from(exam.groups),
      questionsSnapshot: List<QuestionAdmin>.from(ordered),
    );

    db.attempts.insert(0, attempt);
    await _saveDb(db);
    return _toSession(exam, attempt);
  }

  @override
  Future<AttemptSession> getAttemptSession(String attemptId) async {
    final db = await _loadDb();
    final attempt = db.attempts.where((a) => a.id == attemptId).firstOrNull;
    if (attempt == null) {
      throw const NotFoundException('Không tìm thấy lượt làm bài.');
    }
    _checkAttemptAccess(attempt);

    final exam = db.exams
        .where((e) => e.summary.id == attempt.examId)
        .firstOrNull;
    if (exam == null) {
      throw const NotFoundException('Không tìm thấy đề thi.');
    }

    if (attempt.status == 'in_progress' &&
        !_clock.nowUtc().isBefore(attempt.expiresAt)) {
      _gradeAttempt(db, attempt, status: 'expired');
      await _saveDb(db);
    }

    return _toSession(exam, attempt);
  }

  @override
  Future<SaveAnswerResponse> saveAnswer({
    required String attemptId,
    required String questionId,
    required String? selectedOption,
  }) async {
    if (selectedOption != null && !kCanonicalOptions.contains(selectedOption)) {
      throw const AppException(
        'Đáp án lựa chọn không hợp lệ (chỉ A/B/C/D hoặc bỏ chọn).',
        statusCode: 422,
      );
    }

    final db = await _loadDb();
    final attempt = db.attempts.where((a) => a.id == attemptId).firstOrNull;
    if (attempt == null) {
      throw const NotFoundException('Không tìm thấy lượt làm bài.');
    }
    _checkAttemptAccess(attempt);

    if (attempt.status != 'in_progress') {
      throw const AppException(
        'Bài thi đã kết thúc hoặc đã nộp, không thể thay đổi đáp án.',
        statusCode: 400,
      );
    }

    final now = _clock.nowUtc();
    // D01 fix: reject expired answers immediately & finalize attempt as expired.
    if (!now.isBefore(attempt.expiresAt)) {
      _gradeAttempt(db, attempt, status: 'expired');
      await _saveDb(db);
      throw const AppException(
        'Đã hết thời gian làm bài. Hệ thống đã chốt bài và khóa lựa chọn.',
        statusCode: 400,
      );
    }

    // D02 fix: reject question IDs outside this attempt.
    if (!attempt.questionOrder.contains(questionId)) {
      throw const NotFoundException('Câu hỏi không thuộc lượt làm bài này.');
    }

    attempt.answers[questionId] = selectedOption;
    await _saveDb(db);

    final answered = attempt.answers.values
        .where((v) => v != null && v.isNotEmpty)
        .length;
    return SaveAnswerResponse(
      questionId: questionId,
      selectedOption: selectedOption,
      answeredCount: answered,
      unansweredCount: max(0, attempt.totalQuestions - answered),
      savedAt: now,
    );
  }

  @override
  Future<SubmitAttemptResponse> submitAttempt(String attemptId) async {
    final db = await _loadDb();
    final attempt = db.attempts.where((a) => a.id == attemptId).firstOrNull;
    if (attempt == null) {
      throw const NotFoundException('Không tìm thấy lượt làm bài.');
    }
    _checkAttemptAccess(attempt);

    final exam = db.exams
        .where((e) => e.summary.id == attempt.examId)
        .firstOrNull;
    if (exam == null) {
      throw const NotFoundException('Không tìm thấy đề thi.');
    }

    if (attempt.status == 'in_progress') {
      final status = _clock.nowUtc().isBefore(attempt.expiresAt)
          ? 'submitted'
          : 'expired';
      _gradeAttempt(db, attempt, status: status);
      await _saveDb(db);
    }

    return SubmitAttemptResponse(
      id: attempt.id,
      examId: attempt.examId,
      examTitle: attempt.examTitleSnapshot ?? exam.summary.title,
      status: attempt.status,
      startedAt: attempt.startedAt,
      submittedAt: attempt.submittedAt ?? _clock.nowUtc(),
      totalQuestions: attempt.totalQuestions,
      correctCount: attempt.correctCount,
      wrongCount: attempt.wrongCount,
      skippedCount: attempt.skippedCount,
      score: attempt.score,
      toeicScore: attempt.toeicScore,
    );
  }

  @override
  Future<AttemptResultDetail> getAttemptResult(String attemptId) async {
    final db = await _loadDb();
    final attempt = db.attempts.where((a) => a.id == attemptId).firstOrNull;
    if (attempt == null) {
      throw const NotFoundException('Không tìm thấy lượt làm bài.');
    }
    _checkAttemptAccess(attempt);

    // D03 fix: NEVER auto-submit on GET result!
    if (attempt.status == 'in_progress') {
      throw const AppException(
        'Bài thi chưa được nộp nên chưa có kết quả chi tiết.',
        statusCode: 400,
      );
    }

    final exam = db.exams
        .where((e) => e.summary.id == attempt.examId)
        .firstOrNull;
    if (exam == null) {
      throw const NotFoundException('Không tìm thấy đề thi.');
    }

    final questions = attempt.questionsSnapshot ?? exam.questions;
    final groups = attempt.groupsSnapshot ?? exam.groups;
    final qMap = {for (final q in questions) q.id: q};
    final partBuckets = <String, List<int>>{
      'Part 5': [0, 0, 0, 0],
      'Part 6': [0, 0, 0, 0],
      'Part 7': [0, 0, 0, 0],
    };

    final reviewQuestions = <ReviewQuestion>[];
    for (var i = 0; i < attempt.questionOrder.length; i++) {
      final q = qMap[attempt.questionOrder[i]];
      if (q == null) continue;
      final selected = attempt.answers[q.id];
      final bool? isCorrect = (selected == null || selected.isEmpty)
          ? null
          : selected == q.correctOption;
      final bucket = partBuckets['Part ${q.part}']!;
      bucket[3]++;
      if (isCorrect == null) {
        bucket[2]++;
      } else if (isCorrect) {
        bucket[0]++;
      } else {
        bucket[1]++;
      }
      reviewQuestions.add(
        ReviewQuestion(
          id: q.id,
          groupId: q.groupId,
          part: q.part,
          questionNumber: q.questionNumber,
          displayIndex: i + 1,
          content: q.content,
          optionA: q.optionA,
          optionB: q.optionB,
          optionC: q.optionC,
          optionD: q.optionD,
          correctOption: q.correctOption,
          selectedOption: selected,
          isCorrect: isCorrect,
          hint: q.hint,
        ),
      );
    }

    return AttemptResultDetail(
      summary: SubmitAttemptResponse(
        id: attempt.id,
        examId: attempt.examId,
        examTitle: attempt.examTitleSnapshot ?? exam.summary.title,
        status: attempt.status,
        startedAt: attempt.startedAt,
        submittedAt: attempt.submittedAt ?? _clock.nowUtc(),
        totalQuestions: attempt.totalQuestions,
        correctCount: attempt.correctCount,
        wrongCount: attempt.wrongCount,
        skippedCount: attempt.skippedCount,
        score: attempt.score,
        toeicScore: attempt.toeicScore,
      ),
      partStats: partBuckets.map(
        (k, b) => MapEntry(
          k,
          PartResultStat(
            correct: b[0],
            wrong: b[1],
            skipped: b[2],
            total: b[3],
          ),
        ),
      ),
      groups: groups,
      questions: reviewQuestions,
    );
  }

  // -------------------- Lecturer Endpoints --------------------

  @override
  Future<List<ExamSummary>> listAllExams() async {
    _requireLecturer();
    final db = await _loadDb();
    return db.exams.map((e) => _toSummary(db, e)).toList();
  }

  @override
  Future<ImportExamResult> importDocx({
    required String filename,
    required Uint8List bytes,
    String? expectedPrefix,
  }) async {
    _requireLecturer();
    if (!filename.toLowerCase().endsWith('.docx')) {
      throw ImportValidationException(
        message: 'Chỉ hỗ trợ tệp Microsoft Word (.docx).',
        errors: [
          ImportErrorDetail(
            tag: 'FILE',
            message: 'Định dạng "$filename" không hợp lệ.',
          ),
        ],
      );
    }
    final lower = filename.toLowerCase();
    if (lower.contains('invalid') || lower.contains('rollback')) {
      throw const ImportValidationException(
        message: '[Mô phỏng demo] Phát hiện 6 lỗi định dạng. Hệ thống đã hủy import và giữ nguyên dữ liệu.',
        errors: [
          ImportErrorDetail(
            line: 12,
            tag: 'D',
            message: 'Câu 102 bị thiếu hoặc để trống đáp án (D).',
          ),
          ImportErrorDetail(
            line: 16,
            tag: 'KEY',
            message: "Câu 102 có đáp án đúng không hợp lệ 'E'. Chỉ chấp nhận A, B, C hoặc D.",
          ),
          ImportErrorDetail(
            line: 19,
            tag: 'GROUP_END',
            message: "Chưa đóng thẻ [GROUP_END] cho nhóm '131-132'.",
          ),
          ImportErrorDetail(
            line: 19,
            tag: 'END_PASSAGE',
            message: "Nhóm '131-132' chưa đóng thẻ [END_PASSAGE].",
          ),
          ImportErrorDetail(
            line: 18,
            tag: 'PASSAGE',
            message: "Nhóm '131-132' bị thiếu nội dung đoạn văn.",
          ),
          ImportErrorDetail(
            line: 18,
            tag: 'GROUP_START',
            message: "Nhóm '131-132' không chứa câu hỏi nào.",
          ),
        ],
      );
    }

    final db = await _loadDb();
    final template = db.exams.isNotEmpty
        ? db.exams.first
        : (await _seedInitialDb()).exams.first;
    final newExamId = _idGen.nextId('exam-demo');
    final now = _clock.nowUtc();
    final prefix = (expectedPrefix != null && expectedPrefix.trim().isNotEmpty)
        ? expectedPrefix.trim()
        : template.summary.tagPrefix;

    final groupIdMap = <String, String>{};
    final newGroups = <QuestionGroup>[];
    for (final g in template.groups) {
      final newGid = '$newExamId-${g.id}';
      groupIdMap[g.id] = newGid;
      newGroups.add(
        QuestionGroup(
          id: newGid,
          examId: newExamId,
          part: g.part,
          groupCode: g.groupCode,
          title: g.title,
          passageContent: g.passageContent,
          passageImageUrl: g.passageImageUrl,
          orderIndex: g.orderIndex,
          shuffleQuestions: g.shuffleQuestions,
        ),
      );
    }

    final newQuestions = template.questions
        .map(
          (q) => QuestionAdmin(
            id: '$newExamId-${q.id}',
            examId: newExamId,
            groupId: q.groupId != null ? groupIdMap[q.groupId!] : null,
            part: q.part,
            questionNumber: q.questionNumber,
            content: q.content,
            optionA: q.optionA,
            optionB: q.optionB,
            optionC: q.optionC,
            optionD: q.optionD,
            correctOption: q.correctOption,
            hint: q.hint,
            shuffleQuestion: q.shuffleQuestion,
            shuffleAnswers: q.shuffleAnswers,
            orderIndex: q.orderIndex,
          ),
        )
        .toList();

    final summary = ExamSummary(
      id: newExamId,
      title:
          '${filename.replaceAll(RegExp(r'\.docx$', caseSensitive: false), '')} (Mô phỏng Demo)',
      description: 'Bản nháp được mô phỏng từ bộ đề mẫu cục bộ (không parse XML DOCX thật trong chế độ Demo).',
      durationMinutes: template.summary.durationMinutes,
      tagPrefix: prefix,
      shuffleQuestions: template.summary.shuffleQuestions,
      shuffleAnswers: template.summary.shuffleAnswers,
      isPublished: false,
      sourceFilename: filename,
      questionCount: newQuestions.length,
      groupCount: newGroups.length,
      part5Count: newQuestions.where((q) => q.part == 5).length,
      part6Count: newQuestions.where((q) => q.part == 6).length,
      part7Count: newQuestions.where((q) => q.part == 7).length,
      attemptCount: 0,
      createdAt: now,
      updatedAt: now,
    );

    final cloned = ExamDetailAdmin(
      summary: summary,
      groups: newGroups,
      questions: newQuestions,
    );
    db.exams.insert(0, cloned);
    await _saveDb(db);

    return ImportExamResult(
      exam: _toSummary(db, cloned),
      importedQuestions: newQuestions.length,
      importedGroups: newGroups.length,
      isSimulated: true,
      message:
          'Mô phỏng thành công: đã tạo bản nháp "${summary.title}" (${newQuestions.length} câu, ${newGroups.length} nhóm). Chế độ Demo không phân tích XML DOCX thật.',
    );
  }

  @override
  Future<ExamDetailAdmin> getExamDetailAdmin(String examId) async {
    _requireLecturer();
    final db = await _loadDb();
    final exam = db.exams.where((e) => e.summary.id == examId).firstOrNull;
    if (exam == null) {
      throw const NotFoundException('Không tìm thấy đề thi.');
    }
    return ExamDetailAdmin(
      summary: _toSummary(db, exam),
      groups: exam.groups,
      questions: exam.questions,
    );
  }

  @override
  Future<ExamSummary> updateExam(
    String examId, {
    String? title,
    String? description,
    int? durationMinutes,
    bool? shuffleQuestions,
    bool? shuffleAnswers,
  }) async {
    _requireLecturer();
    final db = await _loadDb();
    final idx = db.exams.indexWhere((e) => e.summary.id == examId);
    if (idx < 0) throw const NotFoundException('Không tìm thấy đề thi.');
    final old = db.exams[idx];
    final updatedSummary = ExamSummary(
      id: old.summary.id,
      title: title ?? old.summary.title,
      description: description ?? old.summary.description,
      durationMinutes: durationMinutes ?? old.summary.durationMinutes,
      tagPrefix: old.summary.tagPrefix,
      shuffleQuestions: shuffleQuestions ?? old.summary.shuffleQuestions,
      shuffleAnswers: shuffleAnswers ?? old.summary.shuffleAnswers,
      isPublished: old.summary.isPublished,
      publishedAt: old.summary.publishedAt,
      sourceFilename: old.summary.sourceFilename,
      questionCount: old.questions.length,
      groupCount: old.groups.length,
      part5Count: old.questions.where((q) => q.part == 5).length,
      part6Count: old.questions.where((q) => q.part == 6).length,
      part7Count: old.questions.where((q) => q.part == 7).length,
      attemptCount: db.attempts.where((a) => a.examId == examId).length,
      createdAt: old.summary.createdAt,
      updatedAt: _clock.nowUtc(),
    );
    db.exams[idx] = ExamDetailAdmin(
      summary: updatedSummary,
      groups: old.groups,
      questions: old.questions,
    );
    await _saveDb(db);
    return _toSummary(db, db.exams[idx]);
  }

  @override
  Future<ExamSummary> publishExam(
    String examId, {
    required bool isPublished,
  }) async {
    _requireLecturer();
    final db = await _loadDb();
    final idx = db.exams.indexWhere((e) => e.summary.id == examId);
    if (idx < 0) throw const NotFoundException('Không tìm thấy đề thi.');
    final old = db.exams[idx];
    if (isPublished && old.questions.isEmpty) {
      throw const AppException('Không thể xuất bản đề thi chưa có câu hỏi.');
    }
    final now = _clock.nowUtc();
    final updated = ExamSummary(
      id: old.summary.id,
      title: old.summary.title,
      description: old.summary.description,
      durationMinutes: old.summary.durationMinutes,
      tagPrefix: old.summary.tagPrefix,
      shuffleQuestions: old.summary.shuffleQuestions,
      shuffleAnswers: old.summary.shuffleAnswers,
      isPublished: isPublished,
      publishedAt: isPublished ? now : null,
      sourceFilename: old.summary.sourceFilename,
      questionCount: old.questions.length,
      groupCount: old.groups.length,
      part5Count: old.questions.where((q) => q.part == 5).length,
      part6Count: old.questions.where((q) => q.part == 6).length,
      part7Count: old.questions.where((q) => q.part == 7).length,
      attemptCount: db.attempts.where((a) => a.examId == examId).length,
      createdAt: old.summary.createdAt,
      updatedAt: now,
    );
    db.exams[idx] = ExamDetailAdmin(
      summary: updated,
      groups: old.groups,
      questions: old.questions,
    );
    await _saveDb(db);
    return _toSummary(db, db.exams[idx]);
  }

  @override
  Future<QuestionGroup> updateGroup(
    String examId,
    String groupId, {
    String? title,
    String? passageContent,
    bool? shuffleQuestions,
  }) async {
    _requireLecturer();
    final db = await _loadDb();
    final examIdx = db.exams.indexWhere((e) => e.summary.id == examId);
    if (examIdx < 0) throw const NotFoundException('Không tìm thấy đề thi.');
    final exam = db.exams[examIdx];
    final gIdx = exam.groups.indexWhere((g) => g.id == groupId);
    if (gIdx < 0) throw const NotFoundException('Không tìm thấy nhóm bài đọc.');
    final updated = exam.groups[gIdx].copyWith(
      title: title,
      passageContent: passageContent,
      shuffleQuestions: shuffleQuestions,
    );
    exam.groups[gIdx] = updated;
    await _saveDb(db);
    return updated;
  }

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
  }) async {
    _requireLecturer();
    if (correctOption != null && !kCanonicalOptions.contains(correctOption)) {
      throw const AppException('Đáp án đúng phải thuộc A, B, C hoặc D.');
    }
    final db = await _loadDb();
    final examIdx = db.exams.indexWhere((e) => e.summary.id == examId);
    if (examIdx < 0) throw const NotFoundException('Không tìm thấy đề thi.');
    final exam = db.exams[examIdx];
    final qIdx = exam.questions.indexWhere((q) => q.id == questionId);
    if (qIdx < 0) throw const NotFoundException('Không tìm thấy câu hỏi.');
    final updated = exam.questions[qIdx].copyWith(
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
    exam.questions[qIdx] = updated;
    await _saveDb(db);
    return updated;
  }

  @override
  Future<void> deleteExam(String examId) async {
    _requireLecturer();
    final db = await _loadDb();
    db.exams.removeWhere((e) => e.summary.id == examId);
    db.attempts.removeWhere((a) => a.examId == examId);
    await _saveDb(db);
  }

  @override
  Future<ExamAnalytics> getExamAnalytics(String examId) async {
    _requireLecturer();
    final db = await _loadDb();
    final exam = db.exams.where((e) => e.summary.id == examId).firstOrNull;
    if (exam == null) throw const NotFoundException('Không tìm thấy đề thi.');

    final attempts = db.attempts.where((a) => a.examId == examId).toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final completed = attempts.where((a) => a.status != 'in_progress').toList();

    final scores = completed.map((a) => a.score).toList();
    final toeicScores = completed.map((a) => a.toeicScore).toList();

    final avgScore = scores.isEmpty
        ? 0.0
        : double.parse(
            (scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(2),
          );
    final avgToeic = toeicScores.isEmpty
        ? 0.0
        : double.parse(
            (toeicScores.reduce((a, b) => a + b) / toeicScores.length)
                .toStringAsFixed(1),
          );

    final partTotals = <int, List<int>>{
      5: [0, 0],
      6: [0, 0],
      7: [0, 0],
    };
    final wrongList = <TopWrongQuestion>[];

    for (final q in exam.questions) {
      var wrongHits = 0;
      for (final a in completed) {
        final snapshotQ = a.questionsSnapshot
            ?.where((sq) => sq.id == q.id)
            .firstOrNull;
        final correctKey = snapshotQ?.correctOption ?? q.correctOption;
        final part = snapshotQ?.part ?? q.part;
        partTotals[part]![1]++;
        if (a.answers[q.id] == correctKey) {
          partTotals[part]![0]++;
        } else {
          wrongHits++;
        }
      }
      if (completed.isNotEmpty && wrongHits > 0) {
        wrongList.add(
          TopWrongQuestion(
            questionId: q.id,
            questionNumber: q.questionNumber,
            part: q.part,
            content: q.content,
            correctOption: q.correctOption,
            wrongCount: wrongHits,
            answeredCount: completed.length,
            wrongRate: double.parse(
              ((wrongHits / completed.length) * 100).toStringAsFixed(1),
            ),
          ),
        );
      }
    }

    wrongList.sort((a, b) {
      final byCount = b.wrongCount.compareTo(a.wrongCount);
      return byCount != 0
          ? byCount
          : a.questionNumber.compareTo(b.questionNumber);
    });

    return ExamAnalytics(
      examId: exam.summary.id,
      examTitle: exam.summary.title,
      isPublished: exam.summary.isPublished,
      questionCount: exam.questions.length,
      totalAttempts: attempts.length,
      completedAttempts: completed.length,
      inProgressAttempts: attempts.length - completed.length,
      averageScore: avgScore,
      averageToeicScore: avgToeic,
      highestScore: scores.isEmpty ? 0 : scores.reduce(max),
      lowestScore: scores.isEmpty ? 0 : scores.reduce(min),
      partAccuracy: {
        for (final entry in partTotals.entries)
          'Part ${entry.key}': entry.value[1] == 0
              ? 0.0
              : double.parse(
                  ((entry.value[0] / entry.value[1]) * 100).toStringAsFixed(1),
                ),
      },
      topWrongQuestions: wrongList.take(10).toList(),
      recentAttempts: attempts
          .take(20)
          .map(
            (a) => RecentAttemptStat(
              attemptId: a.id,
              studentEmail: a.studentEmail,
              studentName: a.studentName,
              status: a.status,
              correctCount: a.correctCount,
              wrongCount: a.wrongCount,
              skippedCount: a.skippedCount,
              score: a.score,
              toeicScore: a.toeicScore,
              submittedAt: a.submittedAt,
            ),
          )
          .toList(),
    );
  }
}

class _StoredAttempt {
  _StoredAttempt({
    required this.id,
    required this.examId,
    required this.userId,
    required this.studentEmail,
    required this.status,
    required this.startedAt,
    required this.expiresAt,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
    required this.score,
    required this.toeicScore,
    required this.questionOrder,
    required this.optionOrder,
    required this.answers,
    this.studentName,
    this.submittedAt,
    this.examTitleSnapshot,
    this.groupsSnapshot,
    this.questionsSnapshot,
  });

  final String id;
  final String examId;
  final String userId;
  final String studentEmail;
  final String? studentName;
  String status;
  final DateTime startedAt;
  final DateTime expiresAt;
  DateTime? submittedAt;
  int totalQuestions;
  int correctCount;
  int wrongCount;
  int skippedCount;
  double score;
  int toeicScore;
  final List<String> questionOrder;
  final Map<String, List<String>> optionOrder;
  final Map<String, String?> answers;
  final String? examTitleSnapshot;
  final List<QuestionGroup>? groupsSnapshot;
  final List<QuestionAdmin>? questionsSnapshot;

  factory _StoredAttempt.fromJson(Map<String, dynamic> json) => _StoredAttempt(
    id: json['id'] as String,
    examId: json['exam_id'] as String,
    userId: json['user_id'] as String,
    studentEmail: json['student_email'] as String,
    studentName: json['student_name'] as String?,
    status: json['status'] as String,
    startedAt: DateTime.parse(json['started_at'] as String),
    expiresAt: DateTime.parse(json['expires_at'] as String),
    submittedAt: json['submitted_at'] != null
        ? DateTime.parse(json['submitted_at'] as String)
        : null,
    totalQuestions: (json['total_questions'] as num).toInt(),
    correctCount: (json['correct_count'] as num).toInt(),
    wrongCount: (json['wrong_count'] as num).toInt(),
    skippedCount: (json['skipped_count'] as num).toInt(),
    score: (json['score'] as num).toDouble(),
    toeicScore: (json['toeic_score'] as num).toInt(),
    questionOrder: (json['question_order'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    optionOrder: (json['option_order'] as Map<String, dynamic>).map(
      (k, v) =>
          MapEntry(k, (v as List<dynamic>).map((e) => e as String).toList()),
    ),
    answers: (json['answers'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as String?),
    ),
    examTitleSnapshot: json['exam_title_snapshot'] as String?,
    groupsSnapshot: (json['groups_snapshot'] as List<dynamic>?)
        ?.map((e) => QuestionGroup.fromJson(e as Map<String, dynamic>))
        .toList(),
    questionsSnapshot: (json['questions_snapshot'] as List<dynamic>?)
        ?.map((e) => QuestionAdmin.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'exam_id': examId,
    'user_id': userId,
    'student_email': studentEmail,
    'student_name': studentName,
    'status': status,
    'started_at': startedAt.toUtc().toIso8601String(),
    'expires_at': expiresAt.toUtc().toIso8601String(),
    'submitted_at': submittedAt?.toUtc().toIso8601String(),
    'total_questions': totalQuestions,
    'correct_count': correctCount,
    'wrong_count': wrongCount,
    'skipped_count': skippedCount,
    'score': score,
    'toeic_score': toeicScore,
    'question_order': questionOrder,
    'option_order': optionOrder,
    'answers': answers,
    if (examTitleSnapshot != null) 'exam_title_snapshot': examTitleSnapshot,
    if (groupsSnapshot != null)
      'groups_snapshot': groupsSnapshot!.map((g) => g.toJson()).toList(),
    if (questionsSnapshot != null)
      'questions_snapshot': questionsSnapshot!.map((q) => q.toJson()).toList(),
  };
}

class _DemoDb {
  _DemoDb({required this.exams, required this.attempts});

  final List<ExamDetailAdmin> exams;
  final List<_StoredAttempt> attempts;

  factory _DemoDb.fromJson(Map<String, dynamic> json) => _DemoDb(
    exams: (json['exams'] as List<dynamic>)
        .map((e) => ExamDetailAdmin.fromJson(e as Map<String, dynamic>))
        .toList(),
    attempts: (json['attempts'] as List<dynamic>)
        .map((e) => _StoredAttempt.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Map<String, dynamic> toJson() => {
    'exams': exams.map((e) => e.toJson()).toList(),
    'attempts': attempts.map((a) => a.toJson()).toList(),
  };
}
