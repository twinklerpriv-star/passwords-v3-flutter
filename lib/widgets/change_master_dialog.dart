import 'package:material_ui/material_ui.dart';
import 'password_strength_bar.dart';

class ChangeMasterDialog extends StatefulWidget {
  final Future<String?> Function(String newMasterPassword) onSubmit;

  const ChangeMasterDialog({super.key, required this.onSubmit});

  @override
  State<ChangeMasterDialog> createState() => _ChangeMasterDialogState();
}

class _ChangeMasterDialogState extends State<ChangeMasterDialog> {
  final _formKey = GlobalKey<FormState>();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() {
      _saving = true;
      _errorText = null;
    });
    final err = await widget.onSubmit(_newCtrl.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _errorText = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Master-Passwort ändern'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('change_master_field'),
                controller: _newCtrl,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Neues Master-Passwort',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.length < 4) ? 'Min. 4 Zeichen' : null,
              ),
              const SizedBox(height: 8),
              PasswordStrengthBar(
                password: _newCtrl.text,
                showProgressBar: false,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('change_confirm_field'),
                controller: _confirmCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Neues Passwort bestätigen',
                  border: const OutlineInputBorder(),
                  errorText: _errorText,
                ),
                validator: (v) =>
                    v != _newCtrl.text ? 'Passwörter stimmen nicht überein' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          key: const Key('change_master_submit'),
          onPressed: _saving ? null : _submit,
          child: const Text('Neu verschlüsseln'),
        ),
      ],
    );
  }
}
