// =========================================================================================
// [TÊN FILE: practice_model.dart]
// [VỊ TRÍ]: lib/models/practice_model.dart
// [MỤC ĐÍCH]: Mô hình dữ liệu (Model) cho Phân hệ Luyện tập trắc nghiệm (Pattern MVC).
// =========================================================================================

class PracticeExamModel {
  final String id;
  final String title;
  final String? subjectId;
  final String subjectName;
  final int totalQuestions;
  final int timeLimit;
  final bool isCompleted;
  final int? highestScore;
  final String statusText;

  PracticeExamModel({
    required this.id,
    required this.title,
    this.subjectId,
    required this.subjectName,
    required this.totalQuestions,
    required this.timeLimit,
    required this.isCompleted,
    this.highestScore,
    required this.statusText,
  });

  factory PracticeExamModel.fromJson(Map<String, dynamic> json) {
    return PracticeExamModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subjectId: json['subjectId']?.toString(),
      subjectName: json['subjectName']?.toString() ?? 'Tổng hợp',
      totalQuestions: json['totalQuestions'] is int
          ? json['totalQuestions']
          : int.tryParse(json['totalQuestions']?.toString() ?? '0') ?? 0,
      timeLimit: json['timeLimit'] is int
          ? json['timeLimit']
          : int.tryParse(json['timeLimit']?.toString() ?? '20') ?? 20,
      isCompleted: json['isCompleted'] == true,
      highestScore: json['highestScore'] is int
          ? json['highestScore']
          : int.tryParse(json['highestScore']?.toString() ?? ''),
      statusText: json['statusText']?.toString() ?? 'chưa làm',
    );
  }
}

class PracticeDashboardModel {
  final PracticeExamModel? featuredExam;
  final List<PracticeExamModel> exams;

  PracticeDashboardModel({
    this.featuredExam,
    required this.exams,
  });

  factory PracticeDashboardModel.fromJson(Map<String, dynamic> json) {
    return PracticeDashboardModel(
      featuredExam: json['featuredExam'] != null
          ? PracticeExamModel.fromJson(json['featuredExam'] as Map<String, dynamic>)
          : null,
      exams: (json['exams'] as List?)
              ?.map((e) => PracticeExamModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class PracticeOptionModel {
  final String id;
  final String optionKey;
  final String content;
  final bool isCorrect;

  PracticeOptionModel({
    required this.id,
    required this.optionKey,
    required this.content,
    required this.isCorrect,
  });

  factory PracticeOptionModel.fromJson(Map<String, dynamic> json) {
    return PracticeOptionModel(
      id: json['id']?.toString() ?? '',
      optionKey: json['optionKey']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      isCorrect: json['isCorrect'] == true,
    );
  }
}

class PracticeQuestionModel {
  final String id;
  final int order;
  final String content;
  final String? lessonId;
  final String? lessonTitle;
  final String? explanation;
  final List<PracticeOptionModel> options;

  PracticeQuestionModel({
    required this.id,
    required this.order,
    required this.content,
    this.lessonId,
    this.lessonTitle,
    this.explanation,
    required this.options,
  });

  factory PracticeQuestionModel.fromJson(Map<String, dynamic> json) {
    return PracticeQuestionModel(
      id: json['id']?.toString() ?? '',
      order: json['order'] is int
          ? json['order']
          : int.tryParse(json['order']?.toString() ?? '1') ?? 1,
      content: json['content']?.toString() ?? '',
      lessonId: json['lessonId']?.toString(),
      lessonTitle: json['lessonTitle']?.toString(),
      explanation: json['explanation']?.toString(),
      options: (json['options'] as List?)
              ?.map((e) => PracticeOptionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class PracticePlayQuizModel {
  final String id;
  final String title;
  final String subjectName;
  final int totalQuestions;
  final int timeLimit;
  final List<PracticeQuestionModel> questions;

  PracticePlayQuizModel({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.totalQuestions,
    required this.timeLimit,
    required this.questions,
  });

  factory PracticePlayQuizModel.fromJson(Map<String, dynamic> json) {
    return PracticePlayQuizModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subjectName: json['subjectName']?.toString() ?? '',
      totalQuestions: json['totalQuestions'] is int
          ? json['totalQuestions']
          : int.tryParse(json['totalQuestions']?.toString() ?? '0') ?? 0,
      timeLimit: json['timeLimit'] is int
          ? json['timeLimit']
          : int.tryParse(json['timeLimit']?.toString() ?? '20') ?? 20,
      questions: (json['questions'] as List?)
              ?.map((e) => PracticeQuestionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class QuizAttemptSummaryModel {
  final String attemptId;
  final int score;
  final int correctCount;
  final int totalQuestions;
  final int? timeSpentSeconds;
  final DateTime? submittedAt;

  QuizAttemptSummaryModel({
    required this.attemptId,
    required this.score,
    required this.correctCount,
    required this.totalQuestions,
    this.timeSpentSeconds,
    this.submittedAt,
  });

  factory QuizAttemptSummaryModel.fromJson(Map<String, dynamic> json) {
    return QuizAttemptSummaryModel(
      attemptId: json['attemptId']?.toString() ?? '',
      score: json['score'] is int
          ? json['score']
          : int.tryParse(json['score']?.toString() ?? '0') ?? 0,
      correctCount: json['correctCount'] is int
          ? json['correctCount']
          : int.tryParse(json['correctCount']?.toString() ?? '0') ?? 0,
      totalQuestions: json['totalQuestions'] is int
          ? json['totalQuestions']
          : int.tryParse(json['totalQuestions']?.toString() ?? '0') ?? 0,
      timeSpentSeconds: json['timeSpentSeconds'] is int
          ? json['timeSpentSeconds']
          : int.tryParse(json['timeSpentSeconds']?.toString() ?? ''),
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
    );
  }
}

class QuizResultModel {
  final String attemptId;
  final int score;
  final int correctCount;
  final int totalQuestions;
  final int? timeSpentSeconds;
  final DateTime? submittedAt;
  final String quizTitle;
  final String summaryText;
  final List<PracticeQuestionModel> questions;
  final Map<String, String?> userAnswers;

  QuizResultModel({
    required this.attemptId,
    required this.score,
    required this.correctCount,
    required this.totalQuestions,
    this.timeSpentSeconds,
    this.submittedAt,
    required this.quizTitle,
    required this.summaryText,
    this.questions = const [],
    this.userAnswers = const {},
  });

  factory QuizResultModel.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['userAnswers'];
    final parsedAnswers = <String, String?>{};
    if (rawAnswers is Map) {
      rawAnswers.forEach((key, value) {
        parsedAnswers[key.toString()] = value?.toString();
      });
    }

    return QuizResultModel(
      attemptId: json['attemptId']?.toString() ?? '',
      score: json['score'] is int
          ? json['score']
          : int.tryParse(json['score']?.toString() ?? '0') ?? 0,
      correctCount: json['correctCount'] is int
          ? json['correctCount']
          : int.tryParse(json['correctCount']?.toString() ?? '0') ?? 0,
      totalQuestions: json['totalQuestions'] is int
          ? json['totalQuestions']
          : int.tryParse(json['totalQuestions']?.toString() ?? '0') ?? 0,
      timeSpentSeconds: json['timeSpentSeconds'] is int
          ? json['timeSpentSeconds']
          : int.tryParse(json['timeSpentSeconds']?.toString() ?? ''),
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
      quizTitle: json['quizTitle']?.toString() ?? '',
      summaryText: json['summaryText']?.toString() ?? '',
      questions: (json['questions'] as List?)
              ?.map((e) => PracticeQuestionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      userAnswers: parsedAnswers,
    );
  }
}
