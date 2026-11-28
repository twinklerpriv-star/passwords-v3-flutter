import 'package:material_ui/material_ui.dart';
import 'controllers/vault_controller.dart';
import 'screens/setup_screen.dart';
import 'screens/unlock_screen.dart';
import 'screens/vault_screen.dart';
import 'services/vault_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(PasswordsV3App(repository: FileVaultRepository()));
}

class PasswordsV3App extends StatelessWidget {
  final IVaultRepository repository;

  const PasswordsV3App({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Passwort-Tresor v3',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0E17),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFF38BDF8),
          surface: Color(0xFF161F30),
        ),
      ),
      home: VaultRoot(repository: repository),
    );
  }
}

class VaultRoot extends StatefulWidget {
  final IVaultRepository repository;

  const VaultRoot({super.key, required this.repository});

  @override
  State<VaultRoot> createState() => _VaultRootState();
}

class _VaultRootState extends State<VaultRoot> with WidgetsBindingObserver {
  late final VaultController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = VaultController(repository: widget.repository)..initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _controller.lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        switch (_controller.authState) {
          case VaultAuthState.loading:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          case VaultAuthState.needsSetup:
            return SetupScreen(controller: _controller);
          case VaultAuthState.locked:
            return UnlockScreen(controller: _controller);
          case VaultAuthState.unlocked:
            return VaultScreen(controller: _controller);
        }
      },
    );
  }
}
