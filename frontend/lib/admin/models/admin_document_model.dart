class AdminDocumentModel {
  final String id;
  final String subjectId;
  final String subjectName;
  final String subjectCode;
  final String fileName;
  final String? filePath;
  final int? totalPages;
  final int? fileSizeBytes;
  final double? fileSizeMb;
  final int linkedLessonsCount;
  final String createdAt;
  final String updatedAt;

  AdminDocumentModel({
    required this.id,
    required this.subjectId,
    required this.subjectName,
    required this.subjectCode,
    required this.fileName,
    this.filePath,
    this.totalPages,
    this.fileSizeBytes,
    this.fileSizeMb,
    this.linkedLessonsCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AdminDocumentModel.fromJson(Map<String, dynamic> json) {
    return AdminDocumentModel(
      id: json['id']?.toString() ?? '',
      subjectId: json['subjectId']?.toString() ?? '',
      subjectName: json['subjectName']?.toString() ?? 'Không xác định',
      subjectCode: json['subjectCode']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? '',
      filePath: json['filePath']?.toString(),
      totalPages: (json['totalPages'] as num?)?.toInt(),
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
      fileSizeMb: (json['fileSizeMb'] as num?)?.toDouble(),
      linkedLessonsCount: (json['linkedLessonsCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
    );
  }
}
