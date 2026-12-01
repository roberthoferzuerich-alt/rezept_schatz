import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/recipe_models.dart';
import '../state/app_state.dart';

class UserManualScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const UserManualScreen({
    super.key,
    required this.controller,
  });

  @override
  State<UserManualScreen> createState() => _UserManualScreenState();
}

class _UserManualScreenState extends State<UserManualScreen> {
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  List<_ManualChapter> _chapters = [];

  @override
  void initState() {
    super.initState();
    _loadManual();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadManual() async {
    try {
      final text = await rootBundle.loadString('assets/md/BENUTZERANLEITUNG.md');
      _parseChapters(text);
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _parseChapters(String fullText) {
    // Teilt das Handbuch anhand von ## Kapiteln
    final lines = fullText.split('\n');
    final List<_ManualChapter> list = [];

    String? currentTitle;
    final List<String> currentLines = [];

    for (final line in lines) {
      if (line.startsWith('## ') && !line.startsWith('## Inhaltsverzeichnis')) {
        if (currentTitle != null) {
          list.add(_ManualChapter(
            title: currentTitle,
            content: currentLines.join('\n').trim(),
          ));
          currentLines.clear();
        }
        currentTitle = line.replaceFirst('## ', '').trim();
      } else if (currentTitle != null) {
        currentLines.add(line);
      }
    }

    if (currentTitle != null && currentLines.isNotEmpty) {
      list.add(_ManualChapter(
        title: currentTitle,
        content: currentLines.join('\n').trim(),
      ));
    }

    _chapters = list;
  }

  @override
  Widget build(BuildContext context) {
    final filteredChapters = _chapters.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.title.toLowerCase().contains(q) || c.content.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F6),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE5E5E5))),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Zurück zu Rezepten',
                    onPressed: () => widget.controller.navigateTo(AppSection.recipes),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.menu_book, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Rezeptschatz – Benutzeranleitung',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Suchfeld
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'In der Anleitung suchen (z.B. Nährwerte, Sync, PWA)...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF2E7D32)),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
                  ),
                ),
              ),
            ),

            // Inhalt
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
                  : filteredChapters.isEmpty
                      ? const Center(
                          child: Text(
                            'Keine passenden Kapitel gefunden.',
                            style: TextStyle(color: Colors.black54),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: filteredChapters.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final ch = filteredChapters[index];
                            return _buildChapterCard(ch);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterCard(_ManualChapter ch) {
    // Ermittle Icon passend zum Kapitel
    IconData icon = Icons.article_outlined;
    Color iconColor = const Color(0xFF2E7D32);

    if (ch.title.contains('PWA')) {
      icon = Icons.devices;
    } else if (ch.title.contains('Navigation')) {
      icon = Icons.navigation;
    } else if (ch.title.contains('Nährwerte')) {
      icon = Icons.eco;
      iconColor = Colors.teal.shade700;
    } else if (ch.title.contains('Wege')) {
      icon = Icons.add_circle_outline;
    } else if (ch.title.contains('Einkauf')) {
      icon = Icons.shopping_cart_outlined;
    } else if (ch.title.contains('Menü')) {
      icon = Icons.calendar_month;
    } else if (ch.title.contains('Kategorien')) {
      icon = Icons.label_outline;
    } else if (ch.title.contains('Flutter') || ch.title.contains('Sync')) {
      icon = Icons.smartphone;
      iconColor = Colors.blue.shade700;
    } else if (ch.title.contains('Raspberry') || ch.title.contains('Server')) {
      icon = Icons.dns;
      iconColor = Colors.amber.shade800;
    }

    return Card(
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _searchQuery.isNotEmpty,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          title: Text(
            ch.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _renderSimpleFormattedText(ch.content),
            ),
          ],
        ),
      ),
    );
  }

  Widget _renderSimpleFormattedText(String text) {
    final lines = text.split('\n');
    final List<Widget> widgets = [];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        widgets.add(const SizedBox(height: 6));
      } else if (trimmed.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(
            trimmed.replaceFirst('### ', ''),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF2E7D32),
            ),
          ),
        ));
      } else if (trimmed.startsWith('```')) {
        // Code Block
        final codeLines = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          codeLines.add(lines[i]);
          i++;
        }
        widgets.add(Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF212529),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            codeLines.join('\n'),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Color(0xFFF8F9FA),
            ),
          ),
        ));
      } else if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('• ', style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
              Expanded(
                child: Text(
                  trimmed.substring(2).replaceAll('**', ''),
                  style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.black87),
                ),
              ),
            ],
          ),
        ));
      } else {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            trimmed.replaceAll('**', ''),
            style: const TextStyle(fontSize: 13, height: 1.45, color: Colors.black87),
          ),
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}

class _ManualChapter {
  final String title;
  final String content;

  _ManualChapter({
    required this.title,
    required this.content,
  });
}
