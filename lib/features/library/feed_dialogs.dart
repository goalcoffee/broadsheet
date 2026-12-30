import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/feed_source.dart';
import '../../services/article_extractor_service.dart';
import 'library_provider.dart';

void showAddFeedDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => const _FeedEditorDialog(),
  );
}

void showEditFeedDialog(BuildContext context, FeedSource feed) {
  showDialog<void>(
    context: context,
    builder: (context) => _FeedEditorDialog(existingFeed: feed),
  );
}

class _FeedEditorDialog extends ConsumerStatefulWidget {
  final FeedSource? existingFeed;

  const _FeedEditorDialog({this.existingFeed});

  @override
  ConsumerState<_FeedEditorDialog> createState() => _FeedEditorDialogState();
}

class _FeedEditorDialogState extends ConsumerState<_FeedEditorDialog> {
  static const _defaultCategories = {
    'News',
    'Business',
    'Design',
    'Science',
    'Tech',
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _urlController;
  late final TextEditingController _categoryController;
  late final FocusNode _categoryFocusNode;
  late ReadingMode _selectedReadingMode;
  late final List<String> _allCategories;

  bool get _isEditing => widget.existingFeed != null;

  @override
  void initState() {
    super.initState();
    final feed = widget.existingFeed;
    _titleController = TextEditingController(text: feed?.title ?? '');
    _urlController = TextEditingController(text: feed?.url ?? '');
    _categoryController = TextEditingController(text: feed?.category ?? 'News');
    _categoryFocusNode = FocusNode();
    _selectedReadingMode = feed?.readingMode ?? ReadingMode.feed;

    final currentFeeds = ref.read(libraryProvider).feeds;
    final existingCategories = currentFeeds.map((f) => f.category).toSet();
    _allCategories = {..._defaultCategories, ...existingCategories}.toList()
      ..sort();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _categoryController.dispose();
    _categoryFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final title = _titleController.text.trim();
    final url = LibraryNotifier.normalizeUrl(_urlController.text);
    final category = _categoryController.text.trim();
    final notifier = ref.read(libraryProvider.notifier);

    if (_isEditing) {
      await notifier.updateFeed(
        widget.existingFeed!.id,
        title,
        url,
        category,
        readingMode: _selectedReadingMode,
      );
    } else {
      await notifier.addFeed(
        title,
        url,
        category,
        readingMode: _selectedReadingMode,
      );
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      constraints: const BoxConstraints(maxWidth: 640),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? 'Edit Feed' : 'Add New Feed',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Feed name',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a feed name.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _urlController,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Feed URL',
                          hintText: 'https://example.com/rss',
                        ),
                        validator: (value) {
                          final normalized = LibraryNotifier.normalizeUrl(
                            value ?? '',
                          );
                          if (!ArticleExtractorService.isValidHttpUrl(
                            normalized,
                          )) {
                            return 'Enter a valid http:// or https:// URL.';
                          }
                          final isDuplicate = ref
                              .read(libraryProvider.notifier)
                              .hasDuplicateUrl(
                                normalized,
                                excludeFeedId: widget.existingFeed?.id,
                              );
                          if (isDuplicate) {
                            return 'You are already subscribed to this feed URL.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      RawAutocomplete<String>(
                        textEditingController: _categoryController,
                        focusNode: _categoryFocusNode,
                        optionsBuilder: (TextEditingValue textEditingValue) {
                          if (textEditingValue.text.isEmpty) {
                            return _allCategories;
                          }
                          final query = textEditingValue.text.toLowerCase();
                          return _allCategories.where(
                            (option) => option.toLowerCase().contains(query),
                          );
                        },
                        fieldViewBuilder:
                            (
                              context,
                              textEditingController,
                              focusNode,
                              onFieldSubmitted,
                            ) {
                              return TextFormField(
                                controller: textEditingController,
                                focusNode: focusNode,
                                decoration: const InputDecoration(
                                  labelText: 'Category',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter a category.';
                                  }
                                  return null;
                                },
                              );
                            },
                        optionsViewBuilder: (context, onSelected, options) {
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 4,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 200,
                                  maxWidth: 360,
                                ),
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  itemCount: options.length,
                                  itemBuilder: (context, index) {
                                    final option = options.elementAt(index);
                                    return ListTile(
                                      dense: true,
                                      title: Text(option),
                                      onTap: () => onSelected(option),
                                    );
                                  },
                                ),
                              ),
                            ),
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
                        initialValue: _selectedReadingMode,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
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
                            setState(() => _selectedReadingMode = mode);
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
                    onPressed: _submit,
                    child: Text(_isEditing ? 'Save changes' : 'Add feed'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}