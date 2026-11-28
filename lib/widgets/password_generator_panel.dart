import 'package:material_ui/material_ui.dart';
import '../services/password_generator.dart';

class PasswordGeneratorPanel extends StatefulWidget {
  final ValueChanged<String> onGenerated;

  const PasswordGeneratorPanel({super.key, required this.onGenerated});

  @override
  State<PasswordGeneratorPanel> createState() => _PasswordGeneratorPanelState();
}

class _PasswordGeneratorPanelState extends State<PasswordGeneratorPanel> {
  final _generator = PasswordGenerator();
  int _length = 16;
  bool _upper = true;
  bool _digits = true;
  bool _symbols = true;

  void _triggerGenerate() {
    final pwd = _generator.generate(
      length: _length,
      includeUpper: _upper,
      includeDigits: _digits,
      includeSymbols: _symbols,
    );
    widget.onGenerated(pwd);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF161F30),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Länge: $_length Zeichen'),
              TextButton.icon(
                key: const Key('editor_generate_button'),
                onPressed: _triggerGenerate,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Generieren'),
              ),
            ],
          ),
          Slider(
            min: 8,
            max: 32,
            divisions: 24,
            value: _length.toDouble(),
            onChanged: (v) => setState(() => _length = v.round()),
          ),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('A-Z'),
                selected: _upper,
                onSelected: (v) => setState(() => _upper = v),
              ),
              FilterChip(
                label: const Text('0-9'),
                selected: _digits,
                onSelected: (v) => setState(() => _digits = v),
              ),
              FilterChip(
                label: const Text('!@#'),
                selected: _symbols,
                onSelected: (v) => setState(() => _symbols = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
