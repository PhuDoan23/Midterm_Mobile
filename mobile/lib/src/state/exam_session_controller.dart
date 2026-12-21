import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../core/errors.dart';
import '../core/storage.dart';
import '../models/attempt.dart';
import '../models/exam.dart';
import '../repositories/exam_repository.dart';

enum SaveSyncState { idle, saving, saved, error }

enum QuestionPaletteFilter { all, unanswered, flagged }

class _PendingMutation {
  const _PendingMutation({required this.value, required this.rev});

  final String? value;
  final int rev;

  Map<String, dynamic> toJson() => {'value': value, 'rev': rev};

  factory _PendingMutation.fromJson(Map<String, dynamic> json) =>
      _PendingMutation(
        value: json['value'] as String?,
        rev: (json['rev'] as num?)?.toInt() ?? 1,
      );
}

class ExamSessionController extends ChangeNotifier {
  ExamSessionController({
    required this.repository,
    required this.draftStorage,
    required this.userId,
    required this.attemptId,
    Clock? clock,
  }) : _clock = clock ?? const SystemClock(),
       _useMonotonicElapsed = clock == null;

  final ExamRepository repository;
  final KeyValueStorage draftStorage;
  final String userId;
  final String attemptId;
  final Clock _clock;
  final bool _useMonotonicElapsed;

  static String draftStorageKey(String userId, String attemptId) =>
      'toeic_draft_v1_${userId}_$attemptId';

  AttemptSession? _session;
  final Map<String, QuestionGroup> _groupsMap = {};
  final Map<String, String?> _answers = {};
  final Map<String, int> _questionRev = {};
  final Map<String, _PendingMutation> _pendingMutations = {};
  final Set<String> _flaggedIds = {};
  final Set<String> _unsyncedIds = {};

  int _currentIndex = 0;
  int _remainingSeconds = 0;
  int _anchorRemainingSeconds = 0;
  DateTime? _anchorClockUtc;
  final Stopwatch _stopwatch = Stopwatch();

  bool _loading = true;
  bool _locked = false;
  bool _submitting = false;
  bool _autoExpireTriggered = false;
  bool _finalizingExpired = false;
  bool _pendingExpireSubmit = false;
  bool _draftCleared = false;
  SaveSyncState _saveState = SaveSyncState.idle;
  String? _errorMessage;
  String? _saveErrorMessage;
  QuestionPaletteFilter _paletteFilter = QuestionPaletteFilter.all;
  Future<void> _saveQueue = Future.value();
  Future<void> _draftQueue = Future.value();
  Timer? _ticker;
  bool _disposed = false;
  SubmitAttemptResponse? _finalResult;

  AttemptSession? get session => _session;
  bool get loading => _loading;
  bool get locked => _locked;
  bool get submitting => _submitting;
  bool get pendingExpireSubmit => _pendingExpireSubmit;
  bool get isExpired => _session?.status == 'expired' || _autoExpireTriggered;
  SaveSyncState get saveState => _saveState;
  String? get errorMessage => _errorMessage;
  String? get saveErrorMessage => _saveErrorMessage;
  int get currentIndex => _currentIndex;
  int get remainingSeconds => _remainingSeconds;
  Set<String> get flaggedIds => Set.unmodifiable(_flaggedIds);
  Set<String> get unsyncedIds => Set.unmodifiable(_unsyncedIds);
  QuestionPaletteFilter get paletteFilter => _paletteFilter;
  SubmitAttemptResponse? get finalResult => _finalResult;

  List<StudentQuestion> get questions => _session?.questions ?? const [];
  StudentQuestion? get currentQuestion =>
      (questions.isNotEmpty && _currentIndex < questions.length)
      ? questions[_currentIndex]
      : null;

  QuestionGroup? get currentGroup {
    final gid = currentQuestion?.groupId;
    return gid == null ? null : _groupsMap[gid];
  }

  String? selectedFor(String questionId) => _answers[questionId];
  bool isFlagged(String questionId) => _flaggedIds.contains(questionId);

  int get answeredCount => questions
      .where((q) => _answers[q.id] != null && _answers[q.id]!.isNotEmpty)
      .length;

  int get unansweredCount => max(0, questions.length - answeredCount);

  bool get isWarning => _remainingSeconds <= 600;
  bool get isCritical => _remainingSeconds <= 300;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void _anchorCountdown(int serverRemainingSeconds) {
    _anchorRemainingSeconds = max(0, serverRemainingSeconds);
    _anchorClockUtc = _clock.nowUtc();
    _stopwatch
      ..reset()
      ..start();
    _remainingSeconds = _anchorRemainingSeconds;
  }

  int _elapsedSecondsSinceAnchor() {
    if (_useMonotonicElapsed) {
      return _stopwatch.elapsed.inSeconds;
    }
    final anchor = _anchorClockUtc;
    if (anchor == null) return 0;
    return max(0, _clock.nowUtc().difference(anchor).inSeconds);
  }

  bool _isExpiredError(Object error) {
    if (error is! AppException) return false;
    final lower = error.message.toLowerCase();
    return lower.contains('hết thời gian') ||
        lower.contains('đã kết thúc') ||
        lower.contains('expired');
  }

  Future<void> load() async {
    _loading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final loaded = await repository.getAttemptSession(attemptId);
      _session = loaded;
      _draftCleared = false;
      _groupsMap
        ..clear()
        ..addEntries(loaded.groups.map((g) => MapEntry(g.id, g)));

      _answers.clear();
      for (final q in loaded.questions) {
        _answers[q.id] = q.selectedOption;
      }

      // Restore user/attempt-scoped local draft (flags + pending mutations, incl. changes & clears)
      await _hydrateLocalDraft(loaded);

      // Anchor countdown to server remainingSeconds to avoid device clock skew (R4)
      _anchorCountdown(loaded.remainingSeconds);

      if (!loaded.isInProgress) {
        _locked = true;
        _remainingSeconds = 0;
        _ticker?.cancel();
        _stopwatch.stop();
      } else if (_remainingSeconds <= 0) {
        await _handleTimeExpired();
      } else {
        _startTicker();
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _loading = false;
      _safeNotify();
    }
  }

  Future<void> _hydrateLocalDraft(AttemptSession loaded) async {
    String? raw;
    try {
      raw = await draftStorage.read(draftStorageKey(userId, attemptId));
    } catch (e) {
      _saveErrorMessage = 'Không đọc được bản nháp cục bộ: $e';
      return;
    }
    if (raw == null || raw.isEmpty) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final savedFlags = data['flags'];
      if (savedFlags is List) {
        _flaggedIds
          ..clear()
          ..addAll(savedFlags.whereType<String>());
      }
      final savedIndex = data['current_index'];
      if (savedIndex is int &&
          savedIndex >= 0 &&
          savedIndex < loaded.questions.length) {
        _currentIndex = savedIndex;
      }
      if (!loaded.isInProgress) return;

      // v2 format: explicit pending mutations map (handles A->B and A->null)
      final savedPending = data['pending'];
      if (savedPending is Map<String, dynamic>) {
        _pendingMutations.clear();
        _unsyncedIds.clear();
        for (final entry in savedPending.entries) {
          final qid = entry.key;
          if (!_answers.containsKey(qid)) continue;
          final rawMut = entry.value;
          if (rawMut is Map<String, dynamic>) {
            final mut = _PendingMutation.fromJson(rawMut);
            _answers[qid] = mut.value;
            final nextRev = max(_questionRev[qid] ?? 0, mut.rev);
            _questionRev[qid] = nextRev;
            _pendingMutations[qid] = _PendingMutation(
              value: mut.value,
              rev: nextRev,
            );
            _unsyncedIds.add(qid);
          }
        }
        if (_unsyncedIds.isNotEmpty) {
          _saveState = SaveSyncState.error;
        }
        return;
      }

      // Legacy v1 fallback when only `answers` was stored
      final savedAnswers = data['answers'];
      if (savedAnswers is Map<String, dynamic>) {
        for (final entry in savedAnswers.entries) {
          final qid = entry.key;
          if (_answers.containsKey(qid) &&
              _answers[qid] == null &&
              entry.value is String) {
            final val = entry.value as String;
            final nextRev = (_questionRev[qid] ?? 0) + 1;
            _answers[qid] = val;
            _questionRev[qid] = nextRev;
            _pendingMutations[qid] = _PendingMutation(value: val, rev: nextRev);
            _unsyncedIds.add(qid);
          }
        }
        if (_unsyncedIds.isNotEmpty) {
          _saveState = SaveSyncState.error;
        }
      }
    } catch (_) {
      // Ignore corrupt draft cache cleanly
    }
  }

  /// Serialized draft persistence queue (C2).
  /// Always encodes the latest in-memory state at the moment the queued write runs,
  /// so an older write can never overwrite newer pending mutations on disk,
  /// and never resurrects a draft after `_draftCleared` is set on submit.
  Future<void> _persistLocalDraftSafe() {
    final completer = Completer<void>();
    _draftQueue = _draftQueue.then((_) async {
      try {
        if (_draftCleared) return;
        final payload = jsonEncode({
          'version': 2,
          'pending': {
            for (final entry in _pendingMutations.entries)
              entry.key: entry.value.toJson(),
          },
          'flags': _flaggedIds.toList(),
          'current_index': _currentIndex,
          'updated_at': _clock.nowUtc().toIso8601String(),
        });
        await draftStorage.write(draftStorageKey(userId, attemptId), payload);
      } catch (e) {
        _saveErrorMessage = 'Không lưu được bản nháp cục bộ: $e';
        _saveState = SaveSyncState.error;
        _safeNotify();
      } finally {
        completer.complete();
      }
    });
    return completer.future;
  }

  Future<void> _clearDraftSafe() {
    _draftCleared = true;
    final completer = Completer<void>();
    _draftQueue = _draftQueue.then((_) async {
      try {
        await draftStorage.delete(draftStorageKey(userId, attemptId));
      } catch (_) {
        // Non-fatal after server has accepted submission.
      } finally {
        completer.complete();
      }
    });
    return completer.future;
  }

  void _syncRemainingFromClock() {
    final session = _session;
    if (session == null || !session.isInProgress || _locked) {
      _remainingSeconds = 0;
      return;
    }
    _remainingSeconds = max(
      0,
      _anchorRemainingSeconds - _elapsedSecondsSinceAnchor(),
    );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed || _locked) {
        _ticker?.cancel();
        return;
      }
      _syncRemainingFromClock();
      if (_remainingSeconds <= 0) {
        _ticker?.cancel();
        unawaited(_handleTimeExpired());
      } else {
        _safeNotify();
      }
    });
  }

  /// Called when app returns from background (`AppLifecycleState.resumed`).
  Future<void> onAppResumed() async {
    if (_session == null) return;
    if (_pendingExpireSubmit) {
      await retrySubmitExpired();
      return;
    }
    if (_locked) return;

    _syncRemainingFromClock();
    if (_remainingSeconds <= 0) {
      await _handleTimeExpired();
      return;
    }
    _safeNotify();
  }

  void _lockForExpiration() {
    _autoExpireTriggered = true;
    _locked = true;
    _remainingSeconds = 0;
    _ticker?.cancel();
    _stopwatch.stop();
    _safeNotify();
  }

  Future<void> _handleTimeExpired({bool waitForSaveQueue = true}) async {
    _lockForExpiration();
    if (_finalResult != null || _finalizingExpired) return;
    _finalizingExpired = true;
    _safeNotify();

    try {
      // Avoid deadlocking when triggered from inside a _saveQueue callback (R1).
      if (waitForSaveQueue) {
        try {
          await _saveQueue;
        } catch (_) {
          // Keep locked locally even if save failed
        }
      }
      _finalResult = await repository.submitAttempt(attemptId);
      _pendingExpireSubmit = false;
      _errorMessage = null;
      await _clearDraftSafe();
    } catch (e) {
      _pendingExpireSubmit = true;
      _errorMessage =
          'Hết giờ làm bài. Không thể đồng bộ nộp bài ngay ($e). Bài thi đã bị khóa lựa chọn.';
    } finally {
      _finalizingExpired = false;
      _safeNotify();
    }
  }

  /// Retries submitting an already-expired locked attempt without re-enabling answers (R3).
  Future<SubmitAttemptResponse?> retrySubmitExpired() async {
    if (_finalResult != null) return _finalResult;
    if (_submitting || _finalizingExpired) return null;
    if (!_locked && !_autoExpireTriggered) return null;

    _submitting = true;
    _finalizingExpired = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await _saveQueue;
      final result = await repository.submitAttempt(attemptId);
      _finalResult = result;
      _pendingExpireSubmit = false;
      _errorMessage = null;
      await _clearDraftSafe();
      return result;
    } catch (e) {
      _pendingExpireSubmit = true;
      _errorMessage =
          'Hết giờ làm bài. Vẫn chưa thể đồng bộ nộp bài ($e). Vui lòng thử lại.';
      return null;
    } finally {
      _submitting = false;
      _finalizingExpired = false;
      _safeNotify();
    }
  }

  void goToIndex(int index) {
    if (index < 0 || index >= questions.length) return;
    _currentIndex = index;
    unawaited(_persistLocalDraftSafe());
    _safeNotify();
  }

  void nextQuestion() => goToIndex(_currentIndex + 1);
  void previousQuestion() => goToIndex(_currentIndex - 1);

  void toggleFlag(String questionId) {
    if (_flaggedIds.contains(questionId)) {
      _flaggedIds.remove(questionId);
    } else {
      _flaggedIds.add(questionId);
    }
    unawaited(_persistLocalDraftSafe());
    _safeNotify();
  }

  void setPaletteFilter(QuestionPaletteFilter filter) {
    _paletteFilter = filter;
    _safeNotify();
  }

  List<MapEntry<int, StudentQuestion>> get filteredPaletteEntries {
    final entries = <MapEntry<int, StudentQuestion>>[];
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      final include = switch (_paletteFilter) {
        QuestionPaletteFilter.all => true,
        QuestionPaletteFilter.unanswered =>
          _answers[q.id] == null || _answers[q.id]!.isEmpty,
        QuestionPaletteFilter.flagged => _flaggedIds.contains(q.id),
      };
      if (include) entries.add(MapEntry(i, q));
    }
    return entries;
  }

  /// Selects, replaces, or clears (`null`) using the **canonical original key**.
  /// Enqueues draft persistence and server save synchronously in strict FIFO order (C2).
  /// Guards both success and catch branches by revision (C1).
  Future<void> selectOption(String questionId, String? canonicalKey) async {
    if (_locked || _submitting || _session == null) return;
    _syncRemainingFromClock();
    if (_remainingSeconds <= 0) {
      await _handleTimeExpired();
      return;
    }

    final current = _answers[questionId];
    final next = (canonicalKey != null && canonicalKey == current)
        ? null
        : canonicalKey;

    _answers[questionId] = next;
    final rev = (_questionRev[questionId] ?? 0) + 1;
    _questionRev[questionId] = rev;
    _pendingMutations[questionId] = _PendingMutation(value: next, rev: rev);
    _unsyncedIds.add(questionId);
    _saveState = SaveSyncState.saving;
    _saveErrorMessage = null;
    _safeNotify();

    // Enqueue draft write synchronously (never await storage before enqueueing saveQueue!).
    final draftFuture = _persistLocalDraftSafe();

    final completer = Completer<void>();
    var expiredDuringSave = false;
    _saveQueue = _saveQueue.then((_) async {
      try {
        // Skip superseded mutation before hitting the server.
        if ((_questionRev[questionId] ?? 0) != rev) {
          return;
        }
        await repository.saveAnswer(
          attemptId: attemptId,
          questionId: questionId,
          selectedOption: next,
        );
        // Only clear pending mutation if no newer tap happened for this question.
        if ((_questionRev[questionId] ?? 0) == rev) {
          _pendingMutations.remove(questionId);
          _unsyncedIds.remove(questionId);
          if (_unsyncedIds.isEmpty) {
            _saveState = SaveSyncState.saved;
            _saveErrorMessage = null;
          }
          unawaited(_persistLocalDraftSafe());
          _safeNotify();
        }
      } catch (e) {
        if (_isExpiredError(e)) {
          expiredDuringSave = true;
          _lockForExpiration();
        }
        if ((_questionRev[questionId] ?? 0) == rev) {
          _pendingMutations[questionId] = _PendingMutation(
            value: next,
            rev: rev,
          );
          _unsyncedIds.add(questionId);
          _saveState = SaveSyncState.error;
          _saveErrorMessage = e.toString();
          unawaited(_persistLocalDraftSafe());
          _safeNotify();
        }
      } finally {
        completer.complete();
      }
    });

    await Future.wait([draftFuture, completer.future]);
    await _draftQueue;
    if (expiredDuringSave) {
      await _handleTimeExpired(waitForSaveQueue: false);
    }
  }

  /// Retries all unsynced answers in order.
  /// Enqueues synchronously and guards both success & error paths by revision (C1, C2).
  Future<void> retryUnsynced() async {
    if (_locked || _unsyncedIds.isEmpty) return;
    final toRetry = List<String>.from(_unsyncedIds);
    var expiredDuringRetry = false;
    for (final qid in toRetry) {
      final rev = (_questionRev[qid] ?? 0) + 1;
      _questionRev[qid] = rev;
      final value = _answers[qid];
      _pendingMutations[qid] = _PendingMutation(value: value, rev: rev);
      _saveState = SaveSyncState.saving;
      _safeNotify();
      unawaited(_persistLocalDraftSafe());

      _saveQueue = _saveQueue.then((_) async {
        try {
          if ((_questionRev[qid] ?? 0) != rev) {
            return;
          }
          await repository.saveAnswer(
            attemptId: attemptId,
            questionId: qid,
            selectedOption: value,
          );
          if ((_questionRev[qid] ?? 0) == rev) {
            _pendingMutations.remove(qid);
            _unsyncedIds.remove(qid);
            if (_unsyncedIds.isEmpty && _saveState != SaveSyncState.error) {
              _saveState = SaveSyncState.saved;
              _saveErrorMessage = null;
            }
            unawaited(_persistLocalDraftSafe());
            _safeNotify();
          }
        } catch (e) {
          if (_isExpiredError(e)) {
            expiredDuringRetry = true;
            _lockForExpiration();
          }
          // C1 fix: never overwrite pending/UI state of a newer mutation.
          if ((_questionRev[qid] ?? 0) == rev) {
            _pendingMutations[qid] = _PendingMutation(value: value, rev: rev);
            _unsyncedIds.add(qid);
            _saveState = SaveSyncState.error;
            _saveErrorMessage = e.toString();
            unawaited(_persistLocalDraftSafe());
            _safeNotify();
          }
        }
      });
    }
    await _saveQueue;
    await _draftQueue;
    if (expiredDuringRetry) {
      await _handleTimeExpired(waitForSaveQueue: false);
    }
  }

  /// Flush save queue before submitting; guards against duplicate taps.
  Future<SubmitAttemptResponse?> submit() async {
    if (_submitting) return null;
    if (_finalResult != null) return _finalResult;
    if (_pendingExpireSubmit) return retrySubmitExpired();

    _submitting = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await _saveQueue;
      if (_unsyncedIds.isNotEmpty) {
        await retryUnsynced();
      }
      if (_finalResult != null) {
        return _finalResult;
      }
      if (_unsyncedIds.isNotEmpty && !_locked) {
        _errorMessage =
            'Còn ${_unsyncedIds.length} đáp án chưa đồng bộ lên máy chủ. Vui lòng thử lại hoặc kiểm tra mạng trước khi nộp.';
        return null;
      }
      final result = await repository.submitAttempt(attemptId);
      _finalResult = result;
      _locked = true;
      _pendingExpireSubmit = false;
      _ticker?.cancel();
      _stopwatch.stop();
      await _clearDraftSafe();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _submitting = false;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }
}
