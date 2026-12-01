import 'package:flutter/material.dart';
import '../state/app_state.dart';

/// Triggers a database sync and shows feedback via SnackBar.
/// If authentication or connection fails, opens the configuration/login dialog automatically.
Future<void> triggerDatabaseSyncWithFeedback(
  BuildContext context,
  RezeptSchatzController controller, {
  bool replaceLocal = true,
}) async {
  // If no token and no password are stored yet, open the login/sync dialog directly
  if (controller.apiToken.trim().isEmpty &&
      (controller.userEmail.trim().isEmpty || controller.userPassword.isEmpty)) {
    await showDatabaseSyncDialog(
      context,
      controller,
      initialError:
          'Bitte geben Sie einmalig Ihr Passwort für ${controller.userEmail.isNotEmpty ? controller.userEmail : controller.userName} ein, um die Rezepte aus der Datenbank zu laden.',
    );
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 2),
      content: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Verbinde mit Datenbank (${controller.activeServerUrl})...',
            ),
          ),
        ],
      ),
    ),
  );

  final result = await controller.syncRecipesFromDatabase(
    replaceLocal: replaceLocal,
  );

  if (!context.mounted) return;
  messenger.hideCurrentSnackBar();

  if (result.success) {
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF2E7D32),
        content: Text('✅ ${result.message}'),
      ),
    );
  } else {
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: Colors.red.shade800,
        duration: const Duration(seconds: 5),
        content: Text(result.message),
        action: SnackBarAction(
          label: 'Einstellungen',
          textColor: Colors.white,
          onPressed: () {
            showDatabaseSyncDialog(
              context,
              controller,
              initialError: result.message,
            );
          },
        ),
      ),
    );

    if (result.requiresAuth) {
      await showDatabaseSyncDialog(
        context,
        controller,
        initialError: result.message,
      );
    }
  }
}

/// Shows a modal dialog to configure Server URL, Email & Password and run Database Sync.
Future<void> showDatabaseSyncDialog(
  BuildContext context,
  RezeptSchatzController controller, {
  String? initialError,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => _DatabaseSyncDialog(
      controller: controller,
      initialError: initialError,
    ),
  );
}

class _DatabaseSyncDialog extends StatefulWidget {
  final RezeptSchatzController controller;
  final String? initialError;

  const _DatabaseSyncDialog({
    required this.controller,
    this.initialError,
  });

  @override
  State<_DatabaseSyncDialog> createState() => _DatabaseSyncDialogState();
}

class _DatabaseSyncDialogState extends State<_DatabaseSyncDialog> {
  late final TextEditingController _serverUrlCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late bool _useProd;
  bool _replaceLocal = true;
  bool _obscurePassword = true;
  bool _isRunning = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _useProd = c.useProdServer;
    _serverUrlCtrl = TextEditingController(text: c.activeServerUrl);
    _emailCtrl = TextEditingController(text: c.userEmail);
    _passwordCtrl = TextEditingController(text: c.userPassword);
    _statusMessage = widget.initialError;
  }

  @override
  void dispose() {
    _serverUrlCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSync() async {
    FocusScope.of(context).unfocus();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final c = widget.controller;

    if (email.isEmpty) {
      setState(() {
        _isSuccess = false;
        _statusMessage = 'Bitte geben Sie Ihre Benutzer E-Mail ein.';
      });
      return;
    }
    if (password.isEmpty && c.apiToken.trim().isEmpty) {
      setState(() {
        _isSuccess = false;
        _statusMessage =
            'Bitte geben Sie zuerst Ihr Passwort im Feld unten ein.';
      });
      return;
    }

    setState(() {
      _isRunning = true;
      _statusMessage = 'Verbinde mit ${_serverUrlCtrl.text.trim()} und lade Rezepte...';
      _isSuccess = true;
    });

    c.updateServerConfig(useProdServer: _useProd);

    final result = await c.syncRecipesFromDatabase(
      customServerUrl: _serverUrlCtrl.text.trim(),
      email: email,
      password: password,
      replaceLocal: _replaceLocal,
    );

    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _isSuccess = result.success;
      _statusMessage = result.message;
    });

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF2E7D32),
          content: Text('✅ ${result.message}'),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastSync = widget.controller.lastSyncedAt;
    final lastSyncLabel = lastSync != null
        ? '${lastSync.day.toString().padLeft(2, '0')}.${lastSync.month.toString().padLeft(2, '0')}.${lastSync.year} um ${lastSync.hour.toString().padLeft(2, '0')}:${lastSync.minute.toString().padLeft(2, '0')} Uhr'
        : 'Noch nicht synchronisiert';

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.sync, color: Color(0xFF2E7D32)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Rezepte aus Datenbank aktualisieren',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_statusMessage != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _isSuccess
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isSuccess
                          ? Colors.green.shade300
                          : Colors.red.shade300,
                    ),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _isSuccess
                          ? Colors.green.shade900
                          : Colors.red.shade900,
                    ),
                  ),
                ),
              ],
              Text(
                'Lädt alle Rezepte, Zutaten, Zubereitungsschritte und Kategorien live über die REST-API (/api/v1/sync/pull) von Ihrem Server.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.history,
                      size: 16,
                      color: Color(0xFF1B5E20),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Letzte Aktualisierung: $lastSyncLabel',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Server Selector Chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Raspberry Pi (pironman)'),
                    selected: _useProd,
                    onSelected: (_) {
                      setState(() {
                        _useProd = true;
                        _serverUrlCtrl.text = widget.controller.prodServerUrl;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Laragon Lokal (Dev)'),
                    selected: !_useProd,
                    onSelected: (_) {
                      setState(() {
                        _useProd = false;
                        _serverUrlCtrl.text = widget.controller.devServerUrl;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _serverUrlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Server-URL (z. B. https://rhz.internet-box.ch:8449)',
                  prefixIcon: Icon(Icons.dns_outlined),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Benutzer E-Mail',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Passwort',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),

              CheckboxListTile(
                value: _replaceLocal,
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Nur Datenbank-Rezepte anzeigen (Demo-Rezepte ersetzen)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                onChanged: (val) {
                  setState(() {
                    _replaceLocal = val ?? false;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isRunning ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF2E7D32),
          ),
          onPressed: _isRunning ? null : _runSync,
          icon: _isRunning
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.cloud_download_outlined),
          label: Text(
            _isRunning ? 'Synchronisiere...' : 'Jetzt aktualisieren',
          ),
        ),
      ],
    );
  }
}
