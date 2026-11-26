import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:path_provider/path_provider.dart';
import '../data/sample_entries.dart'; // for availableTags
import '../models/entry.dart';

class CreateEntryScreen extends StatefulWidget {
  const CreateEntryScreen({super.key});

  @override
  State<CreateEntryScreen> createState() => _CreateEntryScreenState();
}

class _CreateEntryScreenState extends State<CreateEntryScreen> {
  // Controllers read what the user typed
  final _titleController = TextEditingController();
  final _textController = TextEditingController();

  // The date chosen for this memory
  DateTime _selectedDate = DateTime.now();

  // Selected tags (a Set prevents duplicates)
  final Set<String> _selectedTags = {};

  // Paths of all chosen photos
  final List<String> _imagePaths = [];

  // Clean up the controllers when the screen closes
  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  // Open the date picker and store the chosen date
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // Open the gallery (several photos can be selected at once),
  // copy them to a safe folder and remember their paths
  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final pickedList = await picker.pickMultiImage(
      imageQuality: 80, // compress slightly to save storage
    );
    if (pickedList.isEmpty) return; // user closed the picker

    // The picker gives temporary paths, so copy the files into the
    // app documents folder where they will not be cleaned up
    final dir = await getApplicationDocumentsDirectory();
    final newPaths = <String>[];
    for (final picked in pickedList) {
      final fileName =
          '${DateTime.now().microsecondsSinceEpoch}_${picked.name}';
      final saved = await File(picked.path).copy('${dir.path}/$fileName');
      newPaths.add(saved.path);
    }

    if (!mounted) return;
    setState(() => _imagePaths.addAll(newPaths));
  }

  // Validate, build the Entry and send it back to the home screen
  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Title cannot be empty'),
          backgroundColor: Colors.red.shade400,
        ),
      );
      return; // stop here, do not save
    }

    final newEntry = Entry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      text: _textController.text.trim(),
      date: _selectedDate,
      tags: _selectedTags.toList(), // convert Set to List
      imagePaths: List.from(_imagePaths), // all chosen photos
    );
    Navigator.pop(context, newEntry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Memory'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title field
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'Give this memory a name',
                prefixIcon: Icon(Icons.title),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            // Text field
            TextField(
              controller: _textController,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What happened?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            // Date picker button
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(DateFormat('EEE, d MMM yyyy').format(_selectedDate)),
            ),
            const SizedBox(height: 16),
            // Tags
            const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: availableTags.map((tag) {
                return FilterChip(
                  label: Text(tag),
                  selected: _selectedTags.contains(tag),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedTags.add(tag);
                      } else {
                        _selectedTags.remove(tag);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            // Photos
            const Text('Photos', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            // Row of chosen photos, each with a remove button
            if (_imagePaths.isNotEmpty) ...[
              SizedBox(
                height: 110,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _imagePaths.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(_imagePaths[index]),
                              width: 110,
                              height: 110,
                              fit: BoxFit.cover,
                            ),
                          ),
                          // Small X in the corner removes this photo
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () {
                                setState(() => _imagePaths.removeAt(index));
                              },
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(2),
                                child: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
            // The button stays visible so more photos can be added
            OutlinedButton.icon(
              onPressed: _pickPhotos,
              icon: const Icon(Icons.photo_library),
              label: Text(_imagePaths.isEmpty ? 'Add Photos' : 'Add more photos'),
            ),
          ],
        ),
      ),
    );
  }
}