import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../controllers/vault_controller.dart';

class UnlockScreen extends StatefulWidget {
  final VaultController controller;

  const UnlockScreen({super.key, required this.controller});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _isUnlocking = false;
  String? _errorMessage;

  int _failedAttempts = 0;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _passwordController.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _submit() async {
    if (_isUnlocking || _cooldownSeconds > 0) return;
    final pass = _passwordController.text;
    if (pass.isEmpty) {
      setState(() => _errorMessage = 'Bitte Master-Passwort eingeben.');
      return;
    }

    setState(() {
      _isUnlocking = true;
      _errorMessage = null;
    });

    final error = await widget.controller.unlock(pass);
    if (!mounted) return;

    if (error != null) {
      _failedAttempts++;
      setState(() {
        _isUnlocking = false;
        _errorMessage = error;
      });
      if (_failedAttempts >= 3) {
        final delaySec = ((_failedAttempts - 2) * 5).clamp(5, 30);
        _startCooldown(delaySec);
      }
    } else {
      _failedAttempts = 0;
      setState(() => _isUnlocking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLockedOut = _cooldownSeconds > 0;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: Color(0xFF00E5FF),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tresor entsperren',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Geben Sie Ihr zentrales Master-Passwort ein, um Ihren Tresor zu entschlüsseln.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    key: const Key('unlock_master_field'),
                    controller: _passwordController,
                    obscureText: _obscure,
                    enabled: !isLockedOut,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Master-Passwort',
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                      border: const OutlineInputBorder(),
                      errorText: _errorMessage,
                    ),
                  ),
                  if (isLockedOut) ...[
                    const SizedBox(height: 12),
                    Container(
                      key: const Key('unlock_cooldown_banner'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.redAccent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'Zu viele Fehlversuche. Bitte $_cooldownSeconds s warten.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    key: const Key('unlock_submit_button'),
                    onPressed: (_isUnlocking || isLockedOut) ? null : _submit,
                    icon: _isUnlocking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_open),
                    label: Text(
                      _isUnlocking
                          ? 'Entschlüssele...'
                          : isLockedOut
                              ? 'Gesperrt ($_cooldownSeconds s)'
                              : 'Entsperren',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
