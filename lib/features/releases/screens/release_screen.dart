import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ReleaseChange {
  final String type;
  final String text;

  const ReleaseChange({
    required this.type,
    required this.text,
  });

  factory ReleaseChange.fromJson(Map<String, dynamic> json) {
    return ReleaseChange(
      type: (json['type'] as String? ?? 'improvement').trim(),
      text: (json['text'] as String? ?? '').trim(),
    );
  }
}

class ReleaseEntry {
  final String version;
  final String date;
  final String title;
  final String summary;
  final List<ReleaseChange> changes;

  const ReleaseEntry({
    required this.version,
    required this.date,
    required this.title,
    required this.summary,
    required this.changes,
  });

  factory ReleaseEntry.fromJson(Map<String, dynamic> json) {
    final rawChanges = json['changes'] as List<dynamic>? ?? const [];
    return ReleaseEntry(
      version: (json['version'] as String? ?? '').trim(),
      date: (json['date'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      summary: (json['summary'] as String? ?? '').trim(),
      changes: rawChanges
          .whereType<Map<String, dynamic>>()
          .map(ReleaseChange.fromJson)
          .toList(growable: false),
    );
  }

  static List<ReleaseEntry> parseList(String jsonSource) {
    final decoded = jsonDecode(jsonSource);
    if (decoded is! List<dynamic>) {
      throw const FormatException('releases.json muss ein JSON-Array enthalten.');
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ReleaseEntry.fromJson)
        .toList(growable: false);
  }

  String get formattedDate {
    final parts = date.split('-');
    if (parts.length == 3) {
      return '${parts[2]}.${parts[1]}.${parts[0]}';
    }
    return date;
  }
}

class ReleaseScreen extends StatefulWidget {
  final String appName;
  final String assetPath;

  const ReleaseScreen({
    super.key,
    this.appName = 'Rezeptschatz',
    this.assetPath = 'assets/md/releases.json',
  });

  @override
  State<ReleaseScreen> createState() => _ReleaseScreenState();
}

class _ReleaseScreenState extends State<ReleaseScreen> {
  late Future<List<ReleaseEntry>> _releasesFuture;

  @override
  void initState() {
    super.initState();
    _releasesFuture = _loadReleases();
  }

  Future<List<ReleaseEntry>> _loadReleases() async {
    final rawJson = await rootBundle.loadString(widget.assetPath, cache: false);
    return ReleaseEntry.parseList(rawJson);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Releases & Neuerungen'),
        centerTitle: false,
      ),
      body: FutureBuilder<List<ReleaseEntry>>(
        future: _releasesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Release-Historie konnte nicht geladen werden.',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final releases = snapshot.data ?? const <ReleaseEntry>[];
          if (releases.isEmpty) {
            return Center(
              child: Text(
                'Noch keine Releases vorhanden.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }

          final latest = releases.first;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: releases.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildHeaderCard(
                      context: context,
                      latest: latest,
                      totalReleases: releases.length,
                    );
                  }
                  final entry = releases[index - 1];
                  final isLatest = index == 1;
                  return Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _buildReleaseCard(
                      context: context,
                      entry: entry,
                      isLatest: isLatest,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderCard({
    required BuildContext context,
    required ReleaseEntry latest,
    required int totalReleases,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  child: const Icon(Icons.new_releases_outlined),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.appName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Aktuelle Version v${latest.version}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onPrimaryContainer
                              .withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _buildMetaChip(
                  context: context,
                  icon: Icons.tag_rounded,
                  label: 'v${latest.version}',
                ),
                _buildMetaChip(
                  context: context,
                  icon: Icons.calendar_today_outlined,
                  label: 'Stand: ${latest.formattedDate}',
                ),
                _buildMetaChip(
                  context: context,
                  icon: Icons.history_rounded,
                  label: totalReleases == 1
                      ? '1 Release'
                      : '$totalReleases Releases',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip({
    required BuildContext context,
    required IconData icon,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildReleaseCard({
    required BuildContext context,
    required ReleaseEntry entry,
    required bool isLatest,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: isLatest ? 2 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isLatest
              ? colorScheme.primary.withValues(alpha: 0.55)
              : colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: isLatest ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'v${entry.version}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                if (isLatest)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Aktuell',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimary,
                      ),
                    ),
                  ),
                Text(
                  entry.formattedDate,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              entry.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            if (entry.summary.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                entry.summary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            if (entry.changes.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              ...entry.changes.map(
                (change) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildChangeRow(context, change),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChangeRow(BuildContext context, ReleaseChange change) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final badge = _changeBadgeStyle(change.type, isDark);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 84),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: badge.background,
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Text(
            badge.label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: badge.foreground,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            change.text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  _ChangeBadgeStyle _changeBadgeStyle(String type, bool isDark) {
    switch (type) {
      case 'feature':
        return _ChangeBadgeStyle(
          label: 'Neu',
          foreground: isDark ? Colors.green.shade200 : Colors.green.shade800,
          background: isDark
              ? Colors.green.shade900.withValues(alpha: 0.45)
              : Colors.green.shade50,
        );
      case 'fix':
        return _ChangeBadgeStyle(
          label: 'Behoben',
          foreground: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
          background: isDark
              ? Colors.orange.shade900.withValues(alpha: 0.45)
              : Colors.orange.shade50,
        );
      case 'improvement':
      default:
        return _ChangeBadgeStyle(
          label: 'Verbessert',
          foreground: isDark ? Colors.blue.shade200 : Colors.blue.shade800,
          background: isDark
              ? Colors.blue.shade900.withValues(alpha: 0.45)
              : Colors.blue.shade50,
        );
    }
  }
}

class _ChangeBadgeStyle {
  final String label;
  final Color foreground;
  final Color background;

  const _ChangeBadgeStyle({
    required this.label,
    required this.foreground,
    required this.background,
  });
}
