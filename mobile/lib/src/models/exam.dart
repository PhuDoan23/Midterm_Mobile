class ExamSummary {
  const ExamSummary({
    required this.id,
    required this.title,
    required this.durationMinutes,
    required this.tagPrefix,
    required this.shuffleQuestions,
    required this.shuffleAnswers,
    required this.isPublished,
    required this.questionCount,
    required this.groupCount,
    required this.part5Count,
    required this.part6Count,
    required this.part7Count,
    required this.attemptCount,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.publishedAt,
    this.sourceFilename,
  });

  final String id;
  final String title;
  final String? description;
  final int durationMinutes;
  final String tagPrefix;
  final bool shuffleQuestions;
  final bool shuffleAnswers;
  final bool isPublished;
  final DateTime? publishedAt;
  final String? sourceFilename;
  final int questionCount;
  final int groupCount;
  final int part5Count;
  final int part6Count;
  final int part7Count;
  final int attemptCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ExamSummary.fromJson(Map<String, dynamic> json) => ExamSummary(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    durationMinutes: (json['duration_minutes'] as num).toInt(),
    tagPrefix: (json['tag_prefix'] as String?) ?? '2386400700',
    shuffleQuestions: (json['shuffle_questions'] as bool?) ?? false,
    shuffleAnswers: (json['shuffle_answers'] as bool?) ?? false,
    isPublished: (json['is_published'] as bool?) ?? false,
    publishedAt: json['published_at'] != null
        ? DateTime.parse(json['published_at'] as String)
        : null,
    sourceFilename: json['source_filename'] as String?,
    questionCount: (json['question_count'] as num).toInt(),
    groupCount: (json['group_count'] as num).toInt(),
    part5Count: (json['part5_count'] as num).toInt(),
    part6Count: (json['part6_count'] as num).toInt(),
    part7Count: (json['part7_count'] as num).toInt(),
    attemptCount: (json['attempt_count'] as num).toInt(),
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'duration_minutes': durationMinutes,
    'tag_prefix': tagPrefix,
    'shuffle_questions': shuffleQuestions,
    'shuffle_answers': shuffleAnswers,
    'is_published': isPublished,
    'published_at': publishedAt?.toUtc().toIso8601String(),
    'source_filename': sourceFilename,
    'question_count': questionCount,
    'group_count': groupCount,
    'part5_count': part5Count,
    'part6_count': part6Count,
    'part7_count': part7Count,
    'attempt_count': attemptCount,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

class QuestionGroup {
  const QuestionGroup({
    required this.id,
    required this.examId,
    required this.part,
    required this.groupCode,
    required this.title,
    required this.passageContent,
    required this.orderIndex,
    required this.shuffleQuestions,
    this.passageImageUrl,
  });

  final String id;
  final String examId;
  final int part;
  final String groupCode;
  final String title;
  final String passageContent;
  final String? passageImageUrl;
  final int orderIndex;
  final bool shuffleQuestions;

  QuestionGroup copyWith({
    String? title,
    String? passageContent,
    String? passageImageUrl,
    bool? shuffleQuestions,
  }) => QuestionGroup(
    id: id,
    examId: examId,
    part: part,
    groupCode: groupCode,
    title: title ?? this.title,
    passageContent: passageContent ?? this.passageContent,
    passageImageUrl: passageImageUrl ?? this.passageImageUrl,
    orderIndex: orderIndex,
    shuffleQuestions: shuffleQuestions ?? this.shuffleQuestions,
  );

  factory QuestionGroup.fromJson(Map<String, dynamic> json) => QuestionGroup(
    id: json['id'] as String,
    examId: json['exam_id'] as String,
    part: (json['part'] as num).toInt(),
    groupCode: json['group_code'] as String,
    title: json['title'] as String,
    passageContent: json['passage_content'] as String,
    passageImageUrl: json['passage_image_url'] as String?,
    orderIndex: (json['order_index'] as num).toInt(),
    shuffleQuestions: (json['shuffle_questions'] as bool?) ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'exam_id': examId,
    'part': part,
    'group_code': groupCode,
    'title': title,
    'passage_content': passageContent,
    'passage_image_url': passageImageUrl,
    'order_index': orderIndex,
    'shuffle_questions': shuffleQuestions,
  };
}

class QuestionAdmin {
  const QuestionAdmin({
    required this.id,
    required this.examId,
    required this.part,
    required this.questionNumber,
    required this.content,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.correctOption,
    required this.shuffleQuestion,
    required this.shuffleAnswers,
    required this.orderIndex,
    this.groupId,
    this.hint,
  });

  final String id;
  final String examId;
  final String? groupId;
  final int part;
  final int questionNumber;
  final String content;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final String correctOption;
  final String? hint;
  final bool shuffleQuestion;
  final bool shuffleAnswers;
  final int orderIndex;

  String optionByKey(String key) => switch (key) {
    'A' => optionA,
    'B' => optionB,
    'C' => optionC,
    'D' => optionD,
    _ => '',
  };

  QuestionAdmin copyWith({
    String? content,
    String? optionA,
    String? optionB,
    String? optionC,
    String? optionD,
    String? correctOption,
    String? hint,
    bool? shuffleQuestion,
    bool? shuffleAnswers,
  }) => QuestionAdmin(
    id: id,
    examId: examId,
    groupId: groupId,
    part: part,
    questionNumber: questionNumber,
    content: content ?? this.content,
    optionA: optionA ?? this.optionA,
    optionB: optionB ?? this.optionB,
    optionC: optionC ?? this.optionC,
    optionD: optionD ?? this.optionD,
    correctOption: correctOption ?? this.correctOption,
    hint: hint ?? this.hint,
    shuffleQuestion: shuffleQuestion ?? this.shuffleQuestion,
    shuffleAnswers: shuffleAnswers ?? this.shuffleAnswers,
    orderIndex: orderIndex,
  );

  factory QuestionAdmin.fromJson(Map<String, dynamic> json) => QuestionAdmin(
    id: json['id'] as String,
    examId: json['exam_id'] as String,
    groupId: json['group_id'] as String?,
    part: (json['part'] as num).toInt(),
    questionNumber: (json['question_number'] as num).toInt(),
    content: json['content'] as String,
    optionA: json['option_a'] as String,
    optionB: json['option_b'] as String,
    optionC: json['option_c'] as String,
    optionD: json['option_d'] as String,
    correctOption: json['correct_option'] as String,
    hint: json['hint'] as String?,
    shuffleQuestion: (json['shuffle_question'] as bool?) ?? true,
    shuffleAnswers: (json['shuffle_answers'] as bool?) ?? true,
    orderIndex: (json['order_index'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'exam_id': examId,
    'group_id': groupId,
    'part': part,
    'question_number': questionNumber,
    'content': content,
    'option_a': optionA,
    'option_b': optionB,
    'option_c': optionC,
    'option_d': optionD,
    'correct_option': correctOption,
    'hint': hint,
    'shuffle_question': shuffleQuestion,
    'shuffle_answers': shuffleAnswers,
    'order_index': orderIndex,
  };
}

class ExamDetailAdmin {
  const ExamDetailAdmin({
    required this.summary,
    required this.groups,
    required this.questions,
  });

  final ExamSummary summary;
  final List<QuestionGroup> groups;
  final List<QuestionAdmin> questions;

  factory ExamDetailAdmin.fromJson(Map<String, dynamic> json) =>
      ExamDetailAdmin(
        summary: ExamSummary.fromJson(json),
        groups: (json['groups'] as List<dynamic>)
            .map((e) => QuestionGroup.fromJson(e as Map<String, dynamic>))
            .toList(),
        questions: (json['questions'] as List<dynamic>)
            .map((e) => QuestionAdmin.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
    ...summary.toJson(),
    'groups': groups.map((e) => e.toJson()).toList(),
    'questions': questions.map((e) => e.toJson()).toList(),
  };
}

class ImportErrorDetail {
  const ImportErrorDetail({required this.message, this.line, this.tag});

  final int? line;
  final String? tag;
  final String message;

  factory ImportErrorDetail.fromJson(Map<String, dynamic> json) =>
      ImportErrorDetail(
        line: (json['line'] as num?)?.toInt(),
        tag: json['tag'] as String?,
        message: (json['message'] as String?) ?? 'Lỗi không xác định.',
      );
}

class ImportExamResult {
  const ImportExamResult({
    required this.exam,
    required this.importedQuestions,
    required this.importedGroups,
    required this.message,
    this.isSimulated = false,
  });

  final ExamSummary exam;
  final int importedQuestions;
  final int importedGroups;
  final String message;
  final bool isSimulated;

  factory ImportExamResult.fromJson(Map<String, dynamic> json) =>
      ImportExamResult(
        exam: ExamSummary.fromJson(json['exam'] as Map<String, dynamic>),
        importedQuestions: (json['imported_questions'] as num).toInt(),
        importedGroups: (json['imported_groups'] as num).toInt(),
        message: json['message'] as String,
      );
}
