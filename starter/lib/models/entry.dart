// A single memory card entry.
// This is the core data model of the whole app — every screen uses this class.
class Entry {
  // Unique identifier — we use the creation timestamp as a simple ID.
  final String id;

  // The short headline of the memory.
  final String title;

  // The longer description text.
  final String text;

  // The date the student assigns to this memory (not necessarily today).
  final DateTime date;

  // Categories/labels for the entry — added in Stage 4.
  final List<String> tags;

  // File paths of the attached photos. An empty list means no photos.
  final List<String> imagePaths;

  const Entry({
    required this.id,
    required this.title,
    required this.text,
    required this.date,
    this.tags = const [],
    this.imagePaths = const [],
  });

  // --- Serialization ---
  // toJson / fromJson let us save and load entries from storage (Stage 3).
  // We write them manually so every line is readable — no code generation magic.

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'text': text,
      'date': date.toIso8601String(), // e.g. "2025-09-01T00:00:00.000"
      'tags': tags,
      'imagePaths': imagePaths,
    };
  }

  factory Entry.fromJson(Map<String, dynamic> json) {
    // New format: a list of photo paths
    var paths = List<String>.from(json['imagePaths'] as List? ?? []);

    // Old format: a single photo path. Convert it so old entries still work.
    final oldPath = json['imagePath'] as String?;
    if (paths.isEmpty && oldPath != null) {
      paths = [oldPath];
    }

    return Entry(
      id: json['id'] as String,
      title: json['title'] as String,
      text: json['text'] as String,
      date: DateTime.parse(json['date'] as String),
      tags: List<String>.from(json['tags'] as List? ?? []),
      imagePaths: paths,
    );
  }

  // copyWith lets you create a modified copy of an entry (useful for editing).
  // e.g.  entry.copyWith(title: 'New title')
  Entry copyWith({
    String? id,
    String? title,
    String? text,
    DateTime? date,
    List<String>? tags,
    List<String>? imagePaths,
  }) {
    return Entry(
      id: id ?? this.id,
      title: title ?? this.title,
      text: text ?? this.text,
      date: date ?? this.date,
      tags: tags ?? this.tags,
      imagePaths: imagePaths ?? this.imagePaths,
    );
  }
}