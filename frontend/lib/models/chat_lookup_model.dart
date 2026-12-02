// =========================================================================================
// [TÊN FILE: chat_lookup_model.dart]
// [VỊ TRÍ]: lib/models/chat_lookup_model.dart
// [MỤC ĐÍCH]: Các Model dữ liệu cho phân hệ Tra cứu AI (AI Lookup / RAG).
// =========================================================================================

class ChatCitationModel {
  final String title;
  final String lessonLabel;
  final String sourceFile;
  final int page;
  final String excerpt;
  final double score;
  final String? subjectId;
  final String? subjectName;
  final String? lessonId;
  final String? lessonTitle;
  final String? documentId;
  final String? filePath;

  const ChatCitationModel({
    required this.title,
    required this.lessonLabel,
    required this.sourceFile,
    required this.page,
    required this.excerpt,
    required this.score,
    this.subjectId,
    this.subjectName,
    this.lessonId,
    this.lessonTitle,
    this.documentId,
    this.filePath,
  });

  factory ChatCitationModel.fromJson(Map<String, dynamic> json) {
    return ChatCitationModel(
      title: (json['title'] ?? 'Giáo trình').toString(),
      lessonLabel: (json['lessonLabel'] ?? 'tr. ${json['page'] ?? 1}').toString(),
      sourceFile: (json['sourceFile'] ?? '').toString(),
      page: (json['page'] as num?)?.toInt() ?? 1,
      excerpt: (json['excerpt'] ?? '').toString(),
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      subjectId: json['subjectId']?.toString(),
      subjectName: json['subjectName']?.toString(),
      lessonId: json['lessonId']?.toString(),
      lessonTitle: json['lessonTitle']?.toString(),
      documentId: json['documentId']?.toString(),
      filePath: json['filePath']?.toString(),
    );
  }
}

class ChatAskResultModel {
  final String answer;
  final List<ChatCitationModel> citations;
  final ChatCitationModel? primaryDocument;

  const ChatAskResultModel({
    required this.answer,
    required this.citations,
    this.primaryDocument,
  });

  factory ChatAskResultModel.fromJson(Map<String, dynamic> json) {
    final rawCitations = (json['citations'] as List<dynamic>?) ?? const [];
    final citations = rawCitations
        .whereType<Map<String, dynamic>>()
        .map(ChatCitationModel.fromJson)
        .toList();

    final rawPrimary = json['primaryDocument'];
    final primary = rawPrimary is Map<String, dynamic>
        ? ChatCitationModel.fromJson(rawPrimary)
        : (citations.isNotEmpty ? citations.first : null);

    return ChatAskResultModel(
      answer: (json['answer'] ?? '').toString(),
      citations: citations,
      primaryDocument: primary,
    );
  }
}

class ChatMessageModel {
  final String id;
  final bool isUser;
  final String text;
  final List<ChatCitationModel> citations;
  final ChatCitationModel? primaryDocument;
  final bool isError;
  final bool animateReveal;

  const ChatMessageModel({
    required this.id,
    required this.isUser,
    required this.text,
    this.citations = const [],
    this.primaryDocument,
    this.isError = false,
    this.animateReveal = false,
  });

  ChatMessageModel copyWith({bool? animateReveal}) {
    return ChatMessageModel(
      id: id,
      isUser: isUser,
      text: text,
      citations: citations,
      primaryDocument: primaryDocument,
      isError: isError,
      animateReveal: animateReveal ?? this.animateReveal,
    );
  }
}
