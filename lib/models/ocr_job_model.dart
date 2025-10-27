/// Model for OCR jobs processed by the desktop worker
class OcrJob {
  final String id;
  final String imageUrl;
  final String imageName;
  final OcrJobStatus status;
  final String? result;
  final String? error;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  OcrJob({
    required this.id,
    required this.imageUrl,
    required this.imageName,
    required this.status,
    this.result,
    this.error,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'image_url': imageUrl,
        'image_name': imageName,
        'status': status.name,
        'result': result,
        'error': error,
        'created_at': createdAt.toIso8601String(),
        'started_at': startedAt?.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
      };

  factory OcrJob.fromJson(Map<String, dynamic> json) {
    return OcrJob(
      id: json['id'] as String,
      imageUrl: json['image_url'] as String,
      imageName: json['image_name'] as String,
      status: OcrJobStatus.values.firstWhere(
        (OcrJobStatus e) => e.name == json['status'],
        orElse: () => OcrJobStatus.pending,
      ),
      result: json['result'] as String?,
      error: json['error'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
    );
  }

  OcrJob copyWith({
    String? id,
    String? imageUrl,
    String? imageName,
    OcrJobStatus? status,
    String? result,
    String? error,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return OcrJob(
      id: id ?? this.id,
      imageUrl: imageUrl ?? this.imageUrl,
      imageName: imageName ?? this.imageName,
      status: status ?? this.status,
      result: result ?? this.result,
      error: error ?? this.error,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  bool get isCompleted => status == OcrJobStatus.completed;
  bool get isFailed => status == OcrJobStatus.failed;
  bool get isProcessing => status == OcrJobStatus.processing;
  bool get isPending => status == OcrJobStatus.pending;
}

/// Status of an OCR job
enum OcrJobStatus {
  pending,
  processing,
  completed,
  failed,
}
