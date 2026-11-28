import 'package:material_ui/material_ui.dart';
import '../services/vault_crypto_service.dart';

/// Wiederverwendbarer Passwort-Stärke-Indikator für Setup & Eintrags-Editor.
class PasswordStrengthBar extends StatelessWidget {
  final String password;
  final bool showProgressBar;

  const PasswordStrengthBar({
    super.key,
    required this.password,
    this.showProgressBar = true,
  });

  static const _labels = [
    'Schwach (min. 8 Zeichen empfohlen)',
    'Mittel',
    'Stark',
    'Sehr stark',
  ];

  static const _colors = [
    Colors.redAccent,
    Colors.orangeAccent,
    Colors.lightGreen,
    Color(0xFF00E5FF),
  ];

  @override
  Widget build(BuildContext context) {
    final score = VaultCryptoService.evaluateStrength(password);
    final color = _colors[score];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showProgressBar) ...[
          LinearProgressIndicator(
            value: (score + 1) / 4,
            backgroundColor: Colors.white12,
            color: color,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          'Stärke: ${_labels[score]}',
          style: TextStyle(color: color, fontSize: 12),
        ),
      ],
    );
  }
}
