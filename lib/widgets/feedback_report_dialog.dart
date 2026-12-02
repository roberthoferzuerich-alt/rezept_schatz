import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/database_sync_service.dart';
import '../state/app_state.dart';

enum FeedbackType {
  bug,
  enhancement,
}

/// Opens a modal dialog to report bugs or request new features/enhancements.
Future<void> showFeedbackReportDialog(
  BuildContext context,
  RezeptSchatzController controller,
) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => FeedbackReportDialog(controller: controller),
  );
}

class FeedbackReportDialog extends StatefulWidget {
  final RezeptSchatzController controller;
  final String appVersion;
  final String recipientEmail;
  final String githubRepoSlug;

  const FeedbackReportDialog({
    super.key,
    required this.controller,
    this.appVersion = '1.2.3',
    this.recipientEmail = 'robert.hofer.zuerich@bluewin.ch',
    this.githubRepoSlug = 'roberthoferzuerich-alt/rezept_schatz',
  });

  @override
  State<FeedbackReportDialog> createState() => _FeedbackReportDialogState();
}

class _FeedbackReportDialogState extends State<FeedbackReportDialog> {
  static const List<String> _areas = [
    'Allgemein',
    'Rezepte & Suche',
    'Rezept-Editor',
    'Einkaufsliste',
    'Menüplaner',
    'KI & Kühlschrank',
    'Kochbuch-Scan (OCR)',
    'Datenbank-Sync & Server',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  FeedbackType _type = FeedbackType.enhancement;
  String _selectedArea = _areas.first;
  bool _includeDeviceMeta = true;
  bool _isSending = false;
  String? _statusMessage;
  bool _isStatusError = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  String get _typeLabel =>
      _type == FeedbackType.bug ? 'Fehler' : 'Erweiterung';

  String _buildSubject() {
    final prefix = _type == FeedbackType.bug ? '[Fehler]' : '[Erweiterung]';
    return '$prefix Rezeptschatz ($_selectedArea): ${_titleCtrl.text.trim()}';
  }

  String _buildReportBody() {
    final buffer = StringBuffer()
      ..writeln('Art: $_typeLabel')
      ..writeln('Bereich: $_selectedArea')
      ..writeln('Titel: ${_titleCtrl.text.trim()}')
      ..writeln()
      ..writeln('Beschreibung:')
      ..writeln(_descriptionCtrl.text.trim());

    if (_includeDeviceMeta) {
      final c = widget.controller;
      buffer
        ..writeln()
        ..writeln('---')
        ..writeln('App: Rezeptschatz v${widget.appVersion}')
        ..writeln('Benutzer: ${c.userName} (${c.userEmail})')
        ..writeln('Server: ${c.prodServerUrl}');
    }
    return buffer.toString();
  }

  bool _validateForm() {
    FocusScope.of(context).unfocus();
    return _formKey.currentState?.validate() ?? false;
  }

  Future<void> _sendDirectlyToServer() async {
    if (!_validateForm()) return;
    setState(() {
      _isSending = true;
      _statusMessage = null;
      _isStatusError = false;
    });

    final c = widget.controller;
    final serverResult = await DatabaseSyncService.sendFeedbackToServer(
      configuredServerUrl: c.prodServerUrl,
      type: _type == FeedbackType.bug ? 'bug' : 'enhancement',
      area: _selectedArea,
      title: _titleCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      appVersion: widget.appVersion,
      userName: _includeDeviceMeta ? c.userName : '',
      userEmail: _includeDeviceMeta ? c.userEmail : '',
      recipientEmail: widget.recipientEmail,
      bearerToken: c.apiToken,
    );

    if (!mounted) return;
    setState(() => _isSending = false);

    if (serverResult.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF2E7D32),
          content: Text('✅ ${serverResult.message}'),
        ),
      );
      Navigator.of(context).pop();
    } else {
      setState(() {
        _isStatusError = true;
        _statusMessage =
            'Direktversand fehlgeschlagen (${serverResult.message}). Bitte Server-Route /api/v1/feedback prüfen oder unten alternativ teilen/kopieren.';
      });
    }
  }

  Future<void> _sendViaMailApp() async {
    if (!_validateForm()) return;
    setState(() => _isSending = true);

    final subject = _buildSubject();
    final body = _buildReportBody();
    final mailUri = Uri(
      scheme: 'mailto',
      path: widget.recipientEmail,
      queryParameters: {
        'subject': subject,
        'body': body,
      },
    );

    bool launched = false;
    try {
      launched = await launchUrl(mailUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }

    if (!mounted) return;
    setState(() => _isSending = false);

    if (launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF2E7D32),
          content: Text('E-Mail-App wurde mit deiner Meldung geöffnet.'),
        ),
      );
      Navigator.of(context).pop();
    } else {
      await _copyToClipboard(
        customMessage:
            'Keine E-Mail-App gefunden – Meldung wurde in die Zwischenablage kopiert.',
      );
    }
  }

  Future<void> _openGitHubIssue() async {
    if (!_validateForm()) return;
    setState(() => _isSending = true);

    final label = _type == FeedbackType.bug ? 'bug' : 'enhancement';
    final uri = Uri.https(
      'github.com',
      '/${widget.githubRepoSlug}/issues/new',
      {
        'title': _buildSubject(),
        'body': _buildReportBody(),
        'labels': label,
      },
    );

    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }

    if (!mounted) return;
    setState(() => _isSending = false);

    if (launched) {
      Navigator.of(context).pop();
    } else {
      await _copyToClipboard(
        customMessage:
            'GitHub konnte nicht geöffnet werden – Meldung wurde kopiert.',
      );
    }
  }

  Future<void> _shareReport() async {
    if (!_validateForm()) return;
    final subject = _buildSubject();
    final body = _buildReportBody();

    try {
      await SharePlus.instance.share(
        ShareParams(
          subject: subject,
          text: '$subject\n\n$body',
        ),
      );
    } catch (_) {
      await _copyToClipboard();
    }
  }

  Future<void> _copyToClipboard({String? customMessage}) async {
    if (!_validateForm()) return;
    final fullText = '${_buildSubject()}\n\n${_buildReportBody()}';
    await Clipboard.setData(ClipboardData(text: fullText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF2E7D32),
        content: Text(
          customMessage ?? 'Meldung wurde in die Zwischenablage kopiert.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.feedback_outlined, color: colorScheme.primary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Erweiterung / Fehler melden',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Melde einen Fehler oder schlage eine neue Funktion für Rezeptschatz vor.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _isStatusError
                          ? colorScheme.errorContainer
                          : colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: _isStatusError
                            ? colorScheme.onErrorContainer
                            : colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SegmentedButton<FeedbackType>(
                  segments: const [
                    ButtonSegment<FeedbackType>(
                      value: FeedbackType.enhancement,
                      icon: Icon(Icons.lightbulb_outline),
                      label: Text('Erweiterung'),
                    ),
                    ButtonSegment<FeedbackType>(
                      value: FeedbackType.bug,
                      icon: Icon(Icons.bug_report_outlined),
                      label: Text('Fehler'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: _isSending
                      ? null
                      : (selection) {
                          setState(() {
                            _type = selection.first;
                          });
                        },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedArea,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Bereich',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _areas
                      .map(
                        (area) => DropdownMenuItem<String>(
                          value: area,
                          child: Text(
                            area,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _isSending
                      ? null
                      : (val) {
                          if (val != null) {
                            setState(() => _selectedArea = val);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  enabled: !_isSending,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Kurzer Titel',
                    hintText: _type == FeedbackType.bug
                        ? 'z. B. Rezeptfoto wird nicht geladen'
                        : 'z. B. Filter nach Zubereitungszeit',
                    prefixIcon: const Icon(Icons.title_rounded),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Bitte einen kurzen Titel eingeben.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionCtrl,
                  enabled: !_isSending,
                  minLines: 4,
                  maxLines: 7,
                  decoration: InputDecoration(
                    labelText: 'Beschreibung',
                    alignLabelWithHint: true,
                    hintText: _type == FeedbackType.bug
                        ? 'Was ist passiert? Wie lässt sich der Fehler nachstellen?'
                        : 'Beschreibe kurz deine Idee oder gewünschte Erweiterung.',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Bitte eine kurze Beschreibung eingeben.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _includeDeviceMeta,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'App-Version (v${widget.appVersion}) & Benutzer-Info anhängen',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onChanged: _isSending
                      ? null
                      : (val) {
                          setState(() => _includeDeviceMeta = val ?? true);
                        },
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _isSending ? null : _sendViaMailApp,
                      icon: const Icon(Icons.email_outlined, size: 16),
                      label: const Text('E-Mail-App'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isSending ? null : _openGitHubIssue,
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('GitHub Issue'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isSending ? null : _shareReport,
                      icon: const Icon(Icons.share_outlined, size: 16),
                      label: const Text('Teilen'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isSending ? null : _copyToClipboard,
                      icon: const Icon(Icons.copy_outlined, size: 16),
                      label: const Text('Kopieren'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton.icon(
          onPressed: _isSending ? null : _sendDirectlyToServer,
          icon: _isSending
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.onPrimary,
                  ),
                )
              : const Icon(Icons.send_rounded),
          label: const Text('Direkt senden'),
        ),
      ],
    );
  }
}
