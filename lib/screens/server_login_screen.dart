import 'package:flutter/material.dart';
import '../state/app_state.dart';

class ServerLoginScreen extends StatefulWidget {
  final RezeptSchatzController controller;
  final String? initialMessage;

  const ServerLoginScreen({
    super.key,
    required this.controller,
    this.initialMessage,
  });

  @override
  State<ServerLoginScreen> createState() => _ServerLoginScreenState();
}

class _ServerLoginScreenState extends State<ServerLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _serverUrlCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passwordCtrl;

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _serverUrlCtrl = TextEditingController(text: c.prodServerUrl);
    _userCtrl = TextEditingController(text: c.userEmail);
    _passwordCtrl = TextEditingController(text: c.userPassword);
    _statusMessage = widget.initialMessage;
  }

  @override
  void dispose() {
    _serverUrlCtrl.dispose();
    _userCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String _resolveDisplayName(String userInput) {
    final normalized = userInput.trim().toLowerCase();
    for (final member in RezeptSchatzController.defaultFamilyUsers) {
      if (member['email']?.toLowerCase() == normalized ||
          member['name']?.toLowerCase() == normalized) {
        return member['name']!;
      }
    }
    if (userInput.contains('@')) {
      final localPart = userInput.split('@').first.trim();
      if (localPart.isNotEmpty) {
        return localPart;
      }
    }
    return userInput.trim();
  }

  Future<void> _submitLogin() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final serverUrl = _serverUrlCtrl.text.trim();
    final user = _userCtrl.text.trim();
    final password = _passwordCtrl.text;
    final c = widget.controller;

    setState(() {
      _isLoading = true;
      _isSuccess = true;
      _statusMessage = 'Verbinde mit $serverUrl...';
    });

    c.updateServerConfig(
      useProdServer: true,
      prodServerUrl: serverUrl,
      userName: _resolveDisplayName(user),
      userEmail: user,
      userPassword: password,
    );

    final result = await c.syncRecipesFromDatabase(
      customServerUrl: serverUrl,
      email: user,
      password: password,
      replaceLocal: true,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _isSuccess = result.success;
      _statusMessage = result.message;
    });

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF2E7D32),
          content: Text('✅ Angemeldet: ${result.message}'),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  void _clearSession() {
    widget.controller.logout();
    _passwordCtrl.clear();
    setState(() {
      _isSuccess = true;
      _statusMessage = 'Sitzung lokal abgemeldet. Bitte neu anmelden.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final c = widget.controller;
    final hasSession = c.apiToken.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Server-Anmeldung'),
        centerTitle: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 0,
                  color: colorScheme.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          child: const Icon(Icons.cloud_done_outlined),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rezeptschatz Server',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hasSession
                                    ? 'Verbunden als ${c.userName} (${c.userEmail})'
                                    : 'Bitte mit Server-URL, Benutzer und Passwort anmelden.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer
                                      .withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_statusMessage != null) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _isSuccess
                                    ? colorScheme.primaryContainer
                                        .withValues(alpha: 0.55)
                                    : colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _statusMessage!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: _isSuccess
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                          TextFormField(
                            controller: _serverUrlCtrl,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.next,
                            enabled: !_isLoading,
                            decoration: const InputDecoration(
                              labelText: 'Server-URL',
                              hintText: 'https://rhz.internet-box.ch:8449',
                              prefixIcon: Icon(Icons.dns_outlined),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final v = (value ?? '').trim();
                              if (v.isEmpty) {
                                return 'Bitte Server-URL eingeben.';
                              }
                              final uri = Uri.tryParse(v);
                              if (uri == null ||
                                  !(uri.scheme == 'http' ||
                                      uri.scheme == 'https') ||
                                  uri.host.isEmpty) {
                                return 'Bitte gültige URL mit http:// oder https:// eingeben.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _userCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !_isLoading,
                            decoration: const InputDecoration(
                              labelText: 'Benutzer (E-Mail)',
                              hintText: 'name@beispiel.ch',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return 'Bitte Benutzer (E-Mail) eingeben.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            enabled: !_isLoading,
                            onFieldSubmitted: (_) => _submitLogin(),
                            decoration: InputDecoration(
                              labelText: 'Passwort',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Passwort anzeigen'
                                    : 'Passwort verbergen',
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
                            ),
                            validator: (value) {
                              if ((value ?? '').isEmpty &&
                                  c.apiToken.trim().isEmpty) {
                                return 'Bitte Passwort eingeben.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _isLoading ? null : _submitLogin,
                            icon: _isLoading
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.login_rounded),
                            label: Text(
                              _isLoading
                                  ? 'Anmeldung läuft...'
                                  : 'Anmelden & verbinden',
                            ),
                          ),
                          if (hasSession) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _isLoading ? null : _clearSession,
                              icon: const Icon(Icons.logout),
                              label: const Text('Sitzung abmelden'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
