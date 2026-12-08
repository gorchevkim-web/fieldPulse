import 'package:flutter/material.dart';

import '../../data/api/fieldpulse_api.dart';
import '../../l10n/app_localizations.dart';
import '../app_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.app});
  final AppViewModel app;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.login(_email.text, _password.text);
    } on ApiException catch (e) {
      setState(
        () => _error = e.kind == ApiErrorKind.network
            ? t.loginNoNetwork
            : t.loginFailed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final expired = widget.app.sessionExpired;
    return Scaffold(
      body: SafeArea(
        child: Center(
          // Scroll view: at 200% font size the form is taller than the screen.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.storefront,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t.appTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(t.loginSubtitle, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    if (expired) _Banner(text: t.sessionExpired),
                    TextFormField(
                      key: const Key('login.email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: t.email,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v != null &&
                              RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim())
                          ? null
                          : t.invalidEmail,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('login.password'),
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: t.password,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v ?? '').length >= 6 ? null : t.passwordTooShort,
                    ),
                    const SizedBox(height: 16),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        // liveRegion: TalkBack / VoiceOver reads the error out loud.
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    FilledButton(
                      key: const Key('login.submit'),
                      onPressed: _busy ? null : _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(t.login),
                    ),
                    const SizedBox(height: 24),
                    _LanguageSwitch(app: widget.app),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(8),
      child: Padding(padding: const EdgeInsets.all(12), child: Text(text)),
    ),
  );
}

class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch({required this.app});
  final AppViewModel app;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      child: SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'en', label: Text(t.english)),
          ButtonSegment(value: 'ar', label: Text(t.arabic)),
        ],
        selected: {app.locale.languageCode},
        onSelectionChanged: (s) => app.setLanguage(s.first),
      ),
    );
  }
}
