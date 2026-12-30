import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/feed_source.dart';
import 'library_provider.dart';

void showAddFeedDialog(BuildContext context, WidgetRef ref) {
  final titleController = TextEditingController();
  final urlController = TextEditingController();

  final currentFeeds = ref.read(libraryProvider);
  final existingCategories = currentFeeds.map((f) => f.category).toSet();
  final defaultCategories = {'News', 'Business', 'Design', 'Science', 'Tech'};
  final allCategories = {...defaultCategories, ...existingCategories}.toList();

  String selectedCategory = 'News';
  ReadingMode selectedReadingMode = ReadingMode.feed;

  showDialog(
    context: context,
    builder: (context) => Dialog(
      shape: Border(),
      constraints: BoxConstraints.expand(width: 720),
      insetPadding: EdgeInsets.all(0),
      child: Container(
        width: 720,
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add New Feed',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StatefulBuilder(
                builder: (context, setState) => ListView(
                  shrinkWrap: true,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Feed name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlController,
                      decoration: const InputDecoration(labelText: 'Feed URL'),
                    ),
                    const SizedBox(height: 12),
                    Autocomplete<String>(
                      initialValue: TextEditingValue(text: selectedCategory),
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return allCategories;
                        }
                        return allCategories.where((String option) {
                          return option.toLowerCase().contains(
                            textEditingValue.text.toLowerCase(),
                          );
                        });
                      },
                      onSelected: (String selection) {
                        selectedCategory = selection;
                      },
                      fieldViewBuilder: (
                        context,
                        textEditingController,
                        focusNode,
                        onFieldSubmitted,
                      ) {
                        textEditingController.addListener(() {
                          selectedCategory = textEditingController.text.trim();
                        });
                        return TextField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration:
                              const InputDecoration(labelText: 'Category'),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Default Reading Mode',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<ReadingMode>(
                      initialValue: selectedReadingMode,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ReadingMode.feed,
                          child: Text('Feed Contents View'),
                        ),
                        DropdownMenuItem(
                          value: ReadingMode.reader,
                          child: Text('Reader View (Readability/Markdown)'),
                        ),
                        DropdownMenuItem(
                          value: ReadingMode.browser,
                          child: Text('External Browser'),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode != null) {
                          setState(() => selectedReadingMode = mode);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    if (titleController.text.isNotEmpty &&
                        urlController.text.isNotEmpty &&
                        selectedCategory.isNotEmpty) {
                      ref
                          .read(libraryProvider.notifier)
                          .addFeed(
                            titleController.text.trim(),
                            urlController.text.trim(),
                            selectedCategory,
                            readingMode: selectedReadingMode,
                          );
                      ref.read(articlesProvider.notifier).refreshArticles();
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Add feed'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void showEditFeedDialog(BuildContext context, WidgetRef ref, FeedSource feed) {
  final titleController = TextEditingController(text: feed.title);
  final urlController = TextEditingController(text: feed.url);

  final currentFeeds = ref.read(libraryProvider);
  final existingCategories = currentFeeds.map((f) => f.category).toSet();
  final defaultCategories = {'News', 'Business', 'Design', 'Science', 'Tech'};
  final allCategories = {...defaultCategories, ...existingCategories}.toList();

  String selectedCategory = feed.category;
  ReadingMode selectedReadingMode = feed.readingMode;

  showDialog(
    context: context,
    builder: (context) => Dialog(
      shape: Border(),
      constraints: BoxConstraints.expand(width: 720),
      insetPadding: EdgeInsets.all(0),
      child: Container(
        width: 720,
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit Feed', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Expanded(
              child: StatefulBuilder(
                builder: (context, setState) => ListView(
                  shrinkWrap: true,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Feed name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlController,
                      decoration: const InputDecoration(labelText: 'Feed URL'),
                    ),
                    const SizedBox(height: 12),
                    Autocomplete<String>(
                      initialValue: TextEditingValue(text: selectedCategory),
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return allCategories;
                        }
                        return allCategories.where((String option) {
                          return option.toLowerCase().contains(
                            textEditingValue.text.toLowerCase(),
                          );
                        });
                      },
                      onSelected: (String selection) {
                        selectedCategory = selection;
                      },
                      fieldViewBuilder: (
                        context,
                        textEditingController,
                        focusNode,
                        onFieldSubmitted,
                      ) {
                        if (textEditingController.text.isEmpty) {
                          textEditingController.text = selectedCategory;
                        }
                        textEditingController.addListener(() {
                          selectedCategory = textEditingController.text.trim();
                        });
                        return TextField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration:
                              const InputDecoration(labelText: 'Category'),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Default Reading Mode',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<ReadingMode>(
                      initialValue: selectedReadingMode,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ReadingMode.feed,
                          child: Text('Feed Contents View'),
                        ),
                        DropdownMenuItem(
                          value: ReadingMode.reader,
                          child: Text('Reader View (Readability/Markdown)'),
                        ),
                        DropdownMenuItem(
                          value: ReadingMode.browser,
                          child: Text('External Browser'),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode != null) {
                          setState(() => selectedReadingMode = mode);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    if (titleController.text.isNotEmpty &&
                        urlController.text.isNotEmpty &&
                        selectedCategory.isNotEmpty) {
                      ref
                          .read(libraryProvider.notifier)
                          .updateFeed(
                            feed.id,
                            titleController.text.trim(),
                            urlController.text.trim(),
                            selectedCategory,
                            readingMode: selectedReadingMode,
                          );
                      ref.read(articlesProvider.notifier).refreshArticles();
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Save changes'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}