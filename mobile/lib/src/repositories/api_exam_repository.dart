import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/errors.dart';
import '../core/storage.dart';
import '../models/analytics.dart';
import '../models/attempt.dart';
import '../models/exam.dart';
import '../models/user.dart';
import 'exam_repository.dart';

/// Real FastAPI HTTP client matching backend/app/api/routes/*.py contract.
/// Strictly NEVER falls back to demo data or loads demo JSON fixtures.
class ApiExamRepository implements ExamRepository {
  ApiExamRepository({
    required String baseUrl,
    required this._tokenStorage,
    http.Client? client,
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  static const String tokenKey = 'toeic_api_jwt_token_v1';

  final String _baseUrl;
  final KeyValueStorage _tokenStorage;
  final http.Client _client;

  @override
  bool get isDemo => false;

  Uri _uri(String path) => Uri.parse('$_baseUrl/api/v1$path');

  Future<Map<String, String>> _authHeaders({bool json = true}) async {
    final token = await _tokenStorage.read(tokenKey);
    if (token == null || token.isEmpty) {
      throw const AuthException('Phiên đăng nhập đã hết hạn.', statusCode: 401);
    }
    return {
      'Authorization': 'Bearer $token',
      if (json) 'Content-Type': 'application/json',
    };
  }

  Map<String, dynamic> _decodeObject(http.Response res) {
    final bodyText = utf8.decode(res.bodyBytes);
    if (bodyText.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(bodyText);
    if (decoded is Map<String, dynamic>) return decoded;
    throw AppException(
      'Phản hồi máy chủ không đúng định dạng JSON.',
      statusCode: res.statusCode,
    );
  }

  Never _throwForResponse(http.Response res) {
    Map<String, dynamic>? body;
    try {
      body = _decodeObject(res);
    } catch (_) {
      body = null;
    }
    final detail = body?['detail']?.toString() ?? body?['message']?.toString();
    switch (res.statusCode) {
      case 401:
      case 403:
        throw AuthException(
          detail ?? 'Không có quyền truy cập hoặc phiên đăng nhập đã hết hạn.',
          statusCode: res.statusCode,
        );
      case 404:
        throw NotFoundException(detail ?? 'Không tìm thấy dữ liệu.');
      case 422:
        final rawErrors = body?['errors'];
        if (rawErrors is List) {
          throw ImportValidationException(
            message: detail ?? 'Dữ liệu không hợp lệ.',
            errors: rawErrors
                .whereType<Map<String, dynamic>>()
                .map(ImportErrorDetail.fromJson)
                .toList(),
            statusCode: 422,
          );
        }
        throw AppException(
          detail ?? 'Dữ liệu gửi lên không hợp lệ.',
          statusCode: 422,
        );
      default:
        throw AppException(
          detail ?? 'Máy chủ gặp lỗi (HTTP ${res.statusCode}).',
          statusCode: res.statusCode,
        );
    }
  }

  Future<http.Response> _safeSend(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 20));
    } on SocketException {
      throw const NetworkException(
        'Không thể kết nối tới máy chủ FastAPI. Kiểm tra API_BASE_URL và mạng.',
      );
    } on http.ClientException catch (e) {
      throw NetworkException('Lỗi kết nối mạng: ${e.message}');
    }
  }

  // -------------------- Auth --------------------

  @override
  Future<UserProfile?> restoreSession() async {
    final token = await _tokenStorage.read(tokenKey);
    if (token == null || token.isEmpty) return null;
    final res = await _safeSend(
      () async => _client.get(_uri('/users/me'), headers: await _authHeaders()),
    );
    if (res.statusCode == 401 || res.statusCode == 403) {
      await _tokenStorage.delete(tokenKey);
      return null;
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      _throwForResponse(res);
    }
    return UserProfile.fromJson(_decodeObject(res));
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final res = await _safeSend(
      () => _client.post(
        _uri('/login/access-token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'username': email.trim(), 'password': password},
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      _throwForResponse(res);
    }
    final payload = _decodeObject(res);
    final accessToken = payload['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const AuthException('Máy chủ không trả về access_token.');
    }
    await _tokenStorage.write(tokenKey, accessToken);

    final meRes = await _safeSend(
      () async => _client.get(_uri('/users/me'), headers: await _authHeaders()),
    );
    if (meRes.statusCode < 200 || meRes.statusCode >= 300) {
      await _tokenStorage.delete(tokenKey);
      _throwForResponse(meRes);
    }
    return UserProfile.fromJson(_decodeObject(meRes));
  }

  @override
  Future<UserProfile> loginDemoRole({required bool asLecturer}) {
    throw const AuthException(
      'Đăng nhập vai trò demo chỉ khả dụng khi chạy APP_MODE=demo.',
    );
  }

  @override
  Future<void> logout() async {
    await _tokenStorage.delete(tokenKey);
  }

  // -------------------- Student --------------------

  @override
  Future<List<ExamSummary>> listPublishedExams() async {
    final res = await _safeSend(
      () async => _client.get(_uri('/exams/'), headers: await _authHeaders()),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    final data = (_decodeObject(res)['data'] as List<dynamic>?) ?? [];
    return data
        .map((e) => ExamSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<AttemptHistoryItem>> listMyAttempts() async {
    final res = await _safeSend(
      () async =>
          _client.get(_uri('/attempts/me'), headers: await _authHeaders()),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    final data = (_decodeObject(res)['data'] as List<dynamic>?) ?? [];
    return data
        .map((e) => AttemptHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<AttemptSession> startExam(String examId) async {
    final res = await _safeSend(
      () async => _client.post(
        _uri('/attempts/start/$examId'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return AttemptSession.fromJson(_decodeObject(res));
  }

  @override
  Future<AttemptSession> getAttemptSession(String attemptId) async {
    final res = await _safeSend(
      () async => _client.get(
        _uri('/attempts/$attemptId'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return AttemptSession.fromJson(_decodeObject(res));
  }

  @override
  Future<SaveAnswerResponse> saveAnswer({
    required String attemptId,
    required String questionId,
    required String? selectedOption,
  }) async {
    final res = await _safeSend(
      () async => _client.put(
        _uri('/attempts/$attemptId/answer'),
        headers: await _authHeaders(),
        body: jsonEncode({
          'question_id': questionId,
          'selected_option': selectedOption,
        }),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return SaveAnswerResponse.fromJson(_decodeObject(res));
  }

  @override
  Future<SubmitAttemptResponse> submitAttempt(String attemptId) async {
    final res = await _safeSend(
      () async => _client.post(
        _uri('/attempts/$attemptId/submit'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return SubmitAttemptResponse.fromJson(_decodeObject(res));
  }

  @override
  Future<AttemptResultDetail> getAttemptResult(String attemptId) async {
    final res = await _safeSend(
      () async => _client.get(
        _uri('/attempts/$attemptId/result'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return AttemptResultDetail.fromJson(_decodeObject(res));
  }

  // -------------------- Lecturer --------------------

  @override
  Future<List<ExamSummary>> listAllExams() async {
    final res = await _safeSend(
      () async =>
          _client.get(_uri('/exams/manage'), headers: await _authHeaders()),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    final data = (_decodeObject(res)['data'] as List<dynamic>?) ?? [];
    return data
        .map((e) => ExamSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ImportExamResult> importDocx({
    required String filename,
    required Uint8List bytes,
    String? expectedPrefix,
  }) async {
    final headers = await _authHeaders(json: false);
    final request = http.MultipartRequest('POST', _uri('/exams/import'))
      ..headers.addAll(headers)
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );
    if (expectedPrefix != null && expectedPrefix.trim().isNotEmpty) {
      request.fields['expected_prefix'] = expectedPrefix.trim();
    }

    http.Response res;
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 45));
      res = await http.Response.fromStream(streamed);
    } on SocketException {
      throw const NetworkException('Không thể gửi tệp DOCX tới máy chủ.');
    } on http.ClientException catch (e) {
      throw NetworkException('Lỗi gửi tệp DOCX: ${e.message}');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return ImportExamResult.fromJson(_decodeObject(res));
  }

  @override
  Future<ExamDetailAdmin> getExamDetailAdmin(String examId) async {
    final res = await _safeSend(
      () async => _client.get(
        _uri('/exams/$examId/manage'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return ExamDetailAdmin.fromJson(_decodeObject(res));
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
    final payload = <String, dynamic>{
      'title': ?title,
      'description': ?description,
      'duration_minutes': ?durationMinutes,
      'shuffle_questions': ?shuffleQuestions,
      'shuffle_answers': ?shuffleAnswers,
    };
    final res = await _safeSend(
      () async => _client.patch(
        _uri('/exams/$examId'),
        headers: await _authHeaders(),
        body: jsonEncode(payload),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return ExamSummary.fromJson(_decodeObject(res));
  }

  @override
  Future<ExamSummary> publishExam(
    String examId, {
    required bool isPublished,
  }) async {
    final res = await _safeSend(
      () async => _client.patch(
        _uri('/exams/$examId/publish'),
        headers: await _authHeaders(),
        body: jsonEncode({'is_published': isPublished}),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return ExamSummary.fromJson(_decodeObject(res));
  }

  @override
  Future<QuestionGroup> updateGroup(
    String examId,
    String groupId, {
    String? title,
    String? passageContent,
    bool? shuffleQuestions,
  }) async {
    final payload = <String, dynamic>{
      'title': ?title,
      'passage_content': ?passageContent,
      'shuffle_questions': ?shuffleQuestions,
    };
    final res = await _safeSend(
      () async => _client.patch(
        _uri('/exams/$examId/groups/$groupId'),
        headers: await _authHeaders(),
        body: jsonEncode(payload),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return QuestionGroup.fromJson(_decodeObject(res));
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
    final payload = <String, dynamic>{
      'content': ?content,
      'option_a': ?optionA,
      'option_b': ?optionB,
      'option_c': ?optionC,
      'option_d': ?optionD,
      'correct_option': ?correctOption,
      'hint': ?hint,
      'shuffle_question': ?shuffleQuestion,
      'shuffle_answers': ?shuffleAnswers,
    };
    final res = await _safeSend(
      () async => _client.patch(
        _uri('/exams/$examId/questions/$questionId'),
        headers: await _authHeaders(),
        body: jsonEncode(payload),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return QuestionAdmin.fromJson(_decodeObject(res));
  }

  @override
  Future<void> deleteExam(String examId) async {
    final res = await _safeSend(
      () async =>
          _client.delete(_uri('/exams/$examId'), headers: await _authHeaders()),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
  }

  @override
  Future<ExamAnalytics> getExamAnalytics(String examId) async {
    final res = await _safeSend(
      () async => _client.get(
        _uri('/exams/$examId/analytics'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throwForResponse(res);
    return ExamAnalytics.fromJson(_decodeObject(res));
  }
}
