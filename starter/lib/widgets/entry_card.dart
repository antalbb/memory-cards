import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../models/entry.dart';

// Colors a card can get. Add or change colors here.
const List<Color> _cardColors = [
  Color(0xFFFFCDD2), // pink
  Color(0xFFFFE0B2), // orange
  Color(0xFFFFF9C4), // yellow
  Color(0xFFC8E6C9), // green
  Color(0xFFB2EBF2), // cyan
  Color(0xFFBBDEFB), // blue
  Color(0xFFD1C4E9), // purple
  Color(0xFFF8BBD0), // rose
];

// Picks a color from the list based on the entry id.
// The same entry always gets the same color.
Color _cardColorFor(Entry entry) {
  var sum = 0;
  for (final unit in entry.id.codeUnits) {
    sum += unit;
  }
  return _cardColors[sum % _cardColors.length];
}

// Returns a color for each tag name
Color _tagColorFor(String tag) {
  const colors = {
    'Travel': Colors.blue,
    'Food': Colors.orange,
    'Erasmus': Colors.purple,
    'Ideas': Colors.green,
    'Culture': Colors.red,
    'Other': Colors.grey,
  };
  return colors[tag] ?? Colors.grey;
}

// A single card shown in the feed for one Entry.
class EntryCard extends StatefulWidget {
  final Entry entry;

  // The text typed in the search bar; matching parts get highlighted
  final String highlight;

  const EntryCard({super.key, required this.entry, this.highlight = ''});

  @override
  State<EntryCard> createState() => _EntryCardState();
}

class _EntryCardState extends State<EntryCard> {
  // false = the long text is closed (3 lines). The arrow opens it.
  bool _expanded = false;

  // Checks if the text needs more than 3 lines in the given width
  bool _isTooLong(String text, TextStyle style, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 3,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    return painter.didExceedMaxLines;
  }

  // Shows a text where every part matching the search is highlighted.
  // maxLines null means the whole text is shown, nothing is cut off.
  Widget _highlightedText(String text, TextStyle? style, {int? maxLines}) {
    final highlight = widget.highlight;
    final overflow =
    maxLines == null ? TextOverflow.visible : TextOverflow.ellipsis;

    // No search active: show a normal text
    if (highlight.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = highlight.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;

    while (true) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index == -1) {
        // No more matches: add the rest of the text
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      // Text before the match
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index)));
      }
      // The matching part, highlighted
      spans.add(
        TextSpan(
          text: text.substring(index, index + highlight.length),
          style: TextStyle(
            backgroundColor: Colors.yellow.shade400,
            color: Colors.black,
          ),
        ),
      );
      start = index + highlight.length;
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  // Open the big view of this entry
  void _openDetail() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EntryDetailScreen(entry: widget.entry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final dateString = DateFormat('EEE, d MMM yyyy').format(entry.date);
    final previewText = entry.text.isEmpty ? 'No description' : entry.text;

    return Card(
      elevation: 8,
      color: _cardColorFor(entry), // a different color for each card
      clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the corners
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      // Tapping the card opens the big view
      child: InkWell(
        onTap: _openDetail,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // First photo as thumbnail, with a badge if there are more
              if (entry.imagePaths.isNotEmpty) ...[
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(entry.imagePaths.first),
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        // If the file is missing, show nothing instead of crashing
                        errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                      ),
                    ),
                    if (entry.imagePaths.length > 1)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_library,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${entry.imagePaths.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              // Title on the left, date on the right
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _highlightedText(
                      entry.title,
                      Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dateString,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Text preview. Long texts get an arrow that opens the full text.
              LayoutBuilder(
                builder: (context, constraints) {
                  final style = Theme.of(context).textTheme.bodyMedium ??
                      const TextStyle();
                  final tooLong =
                  _isTooLong(previewText, style, constraints.maxWidth);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Fades between the closed (3 lines) and open (full) text
                      AnimatedCrossFade(
                        firstChild: SizedBox(
                          width: double.infinity,
                          child: _highlightedText(previewText, style, maxLines: 3),
                        ),
                        secondChild: SizedBox(
                          width: double.infinity,
                          child: _highlightedText(previewText, style),
                        ),
                        crossFadeState: _expanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 200),
                        alignment: Alignment.topLeft,
                        sizeCurve: Curves.easeInOut,
                      ),
                      if (tooLong)
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: () => setState(() => _expanded = !_expanded),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                _expanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              // Tag chips, only shown when the entry has tags
              if (entry.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: entry.tags.map((tag) {
                    return Chip(
                      label: Text(tag),
                      backgroundColor: _tagColorFor(tag).withValues(alpha: 0.2),
                      side: BorderSide(color: _tagColorFor(tag)),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// The big view of one entry: all photos (swipe left and right),
// the full text, date and tags.
class EntryDetailScreen extends StatefulWidget {
  final Entry entry;

  const EntryDetailScreen({super.key, required this.entry});

  @override
  State<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends State<EntryDetailScreen> {
  // Controls the swipeable photo list
  final _pageController = PageController();

  // Index of the photo that is currently shown
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final color = _cardColorFor(entry);
    final photoCount = entry.imagePaths.length;
    final dateString = DateFormat('EEEE, d MMMM yyyy').format(entry.date);

    return Scaffold(
      backgroundColor: color,
      appBar: AppBar(
        backgroundColor: color,
        scrolledUnderElevation: 0,
        title: Text(
          entry.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Swipeable photos
            if (photoCount > 0) ...[
              SizedBox(
                height: 280,
                child: Stack(
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: photoCount,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(
                            File(entry.imagePaths[index]),
                            width: double.infinity,
                            fit: BoxFit.cover,
                            // If the file is missing, show a placeholder
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: Colors.black12,
                                  child: const Center(
                                    child: Icon(Icons.broken_image, size: 48),
                                  ),
                                ),
                          ),
                        );
                      },
                    ),
                    // "2 / 5" counter in the corner
                    if (photoCount > 1)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_currentPage + 1} / $photoCount',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Dots below the photos
              if (photoCount > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < photoCount; i++)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _currentPage
                              ? Colors.black87
                              : Colors.black26,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
            ],
            // Title
            Text(
              entry.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            // Date
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: Colors.black54),
                const SizedBox(width: 8),
                Text(
                  dateString,
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // The full text, nothing is cut off here
            Text(
              entry.text.isEmpty ? 'No description' : entry.text,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            // Tags
            if (entry.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: entry.tags.map((tag) {
                  return Chip(
                    label: Text(tag),
                    backgroundColor: _tagColorFor(tag).withValues(alpha: 0.2),
                    side: BorderSide(color: _tagColorFor(tag)),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}