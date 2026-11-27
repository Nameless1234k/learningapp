class AdminExamModel {
  final String id;
  final String title;
  final String? subjectId;
  final String subjectName;
  final int totalQuestions;
  final int timeLimit;
  final String createdAt;

  AdminExamModel({
    required this.id,
    required this.title,
    this.subjectId,
    required this.subjectName,
    required this.totalQuestions,
    required this.timeLimit,
    required this.createdAt,
  });

  factory AdminExamModel.fromJson(Map<String, dynamic> json) {
    return AdminExamModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subjectId: json['subjectId']?.toString(),
      subjectName: json['subjectName']?.toString() ?? 'Chưa phân loại',
      totalQuestions: json['totalQuestions'] is int
          ? json['totalQuestions']
          : int.tryParse(json['totalQuestions']?.toString() ?? '0') ?? 0,
      timeLimit: json['timeLimit'] is int
          ? json['timeLimit']
          : int.tryParse(json['timeLimit']?.toString() ?? '20') ?? 20,
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class QuestionOptionModel {
  final String? id;
  final String optionKey;
  final String content;
  final bool isCorrect;

  QuestionOptionModel({
    this.id,
    required this.optionKey,
    required this.content,
    required this.isCorrect,
  });

  factory QuestionOptionModel.fromJson(Map<String, dynamic> json) {
    return QuestionOptionModel(
      id: json['id']?.toString(),
      optionKey: json['optionKey']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      isCorrect: json['isCorrect'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'optionKey': optionKey,
      'content': content,
      'isCorrect': isCorrect,
    };
  }
}

class QuestionModel {
  final String? id;
  final String? lessonId;
  final String? lessonTitle;
  final String content;
  final String? explanation;
  final int order;
  final List<QuestionOptionModel> options;

  QuestionModel({
    this.id,
    this.lessonId,
    this.lessonTitle,
    required this.content,
    this.explanation,
    required this.order,
    required this.options,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    final opts = (json['options'] as List?)
            ?.map((e) => QuestionOptionModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
    return QuestionModel(
      id: json['id']?.toString(),
      lessonId: json['lessonId']?.toString(),
      lessonTitle: json['lessonTitle']?.toString(),
      content: json['content']?.toString() ?? '',
      explanation: json['explanation']?.toString(),
      order: json['order'] is int
          ? json['order']
          : int.tryParse(json['order']?.toString() ?? '1') ?? 1,
      options: opts,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (lessonId != null) 'lessonId': lessonId,
      'content': content,
      if (explanation != null) 'explanation': explanation,
      'order': order,
      'options': options.map((e) => e.toJson()).toList(),
    };
  }
}

class AdminExamDetailModel {
  final String id;
  final String title;
  final String subjectId;
  final String subjectName;
  final int timeLimit;
  final int totalQuestions;
  final String createdAt;
  final List<QuestionModel> questions;

  AdminExamDetailModel({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.subjectName,
    required this.timeLimit,
    required this.totalQuestions,
    required this.createdAt,
    required this.questions,
  });

  factory AdminExamDetailModel.fromJson(Map<String, dynamic> json) {
    final qs = (json['questions'] as List?)
            ?.map((e) => QuestionModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
    return AdminExamDetailModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subjectId: json['subjectId']?.toString() ?? '',
      subjectName: json['subjectName']?.toString() ?? '',
      timeLimit: json['timeLimit'] is int
          ? json['timeLimit']
          : int.tryParse(json['timeLimit']?.toString() ?? '20') ?? 20,
      totalQuestions: json['totalQuestions'] is int
          ? json['totalQuestions']
          : int.tryParse(json['totalQuestions']?.toString() ?? '0') ?? 0,
      createdAt: json['createdAt']?.toString() ?? '',
      questions: qs,
    );
  }
}
