import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../../widgets/cinema_loader.dart';

Future<bool> showAuthSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AuthSheet(),
  );
  return result == true;
}

class AuthSheet extends StatefulWidget {
  const AuthSheet({super.key});

  @override
  State<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<AuthSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isRegister = false;
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    final appState = context.read<AppState>();
    try {
      if (_isRegister) {
        await appState.register(
          _emailController.text,
          _passwordController.text,
          _nameController.text,
        );
      } else {
        await appState.login(_emailController.text, _passwordController.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final googleSignIn = GoogleSignIn(
        serverClientId:
            AppConfig.googleClientId.isNotEmpty ? AppConfig.googleClientId : null,
        scopes: const ['email', 'profile'],
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Google no entregó un token de identidad válido.');
      }
      if (!mounted) return;
      await context.read<AppState>().loginWithGoogle(idToken);
      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (mounted) {
        setState(() => _error = err.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.authUser;
    final isDark = appState.isDark;
    final bgColor = isDark ? const Color(0xFF141416) : const Color(0xFFFBFAFF);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0x261A1824);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: AnimatedSize(
          duration: CinemaMotion.medium,
          curve: CinemaMotion.easeOut,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text(
                    'CIN SEVEN · TU CUENTA',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                    tooltip: 'Cerrar',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (user != null) ...[
                Text(
                  'Hola, ${user.displayName}.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 28,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sesión iniciada como ${user.email}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                      ),
                ),
                const SizedBox(height: 20),
                CinemaPressable(
                  onTap: () async {
                    await appState.signOut();
                    if (context.mounted) Navigator.of(context).pop(false);
                  },
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await appState.signOut();
                      if (context.mounted) Navigator.of(context).pop(false);
                    },
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Cerrar sesión'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isDark ? Colors.white : AppColors.lightAccent,
                      side: BorderSide(
                        color: AppColors.accent.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ] else ...[
                AnimatedSwitcher(
                  duration: CinemaMotion.fast,
                  child: Align(
                    key: ValueKey(_isRegister),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _isRegister ? 'Crea tu cuenta.' : 'Qué bueno verte.',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontSize: 28,
                              ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Guarda tus películas favoritas y vuelve a encontrarlas.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 18),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      if (_isRegister) ...[
                        CinemaReveal(
                          duration: CinemaMotion.fast,
                          child: TextFormField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Nombre del perfil',
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (v.length < 2 || v.length > 40) {
                                return 'Usa entre 2 y 40 caracteres.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final v = val?.trim() ?? '';
                          if (v.isEmpty || !v.contains('@')) {
                            return 'Ingresa un correo válido.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Contraseña',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final v = val ?? '';
                          if (_isRegister && v.length < 8) {
                            return 'Mínimo 8 caracteres.';
                          }
                          if (v.isEmpty) return 'Ingresa tu contraseña.';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                CinemaPressable(
                  onTap: _busy ? null : _submit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _busy
                          ? AppColors.accent.withValues(alpha: 0.65)
                          : AppColors.accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: _busy
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CinemaFilmReelLoader(
                                size: 18,
                                color: Color(0xFF111111),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Un momento…',
                                style: TextStyle(
                                  color: Color(0xFF111111),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _isRegister ? 'Crear cuenta' : 'Iniciar sesión',
                            style: const TextStyle(
                              color: Color(0xFF111111),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Divider(color: borderColor)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'o',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Expanded(child: Divider(color: borderColor)),
                  ],
                ),
                const SizedBox(height: 14),
                if (AppConfig.googleClientId.isNotEmpty)
                  CinemaPressable(
                    onTap: _busy ? null : _handleGoogleSignIn,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _handleGoogleSignIn,
                      icon: const Icon(Icons.g_mobiledata, size: 24),
                      label: const Text('Continuar con Google'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(color: borderColor),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Acceso con Google disponible al completar su configuración (GOOGLE_CLIENT_ID).',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontSize: 11),
                    ),
                  ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => setState(() {
                    _error = '';
                    _isRegister = !_isRegister;
                  }),
                  child: Text(
                    _isRegister
                        ? '¿Ya tienes cuenta? Inicia sesión'
                        : '¿No tienes cuenta? Crear una',
                    style:
                        const TextStyle(color: AppColors.accent, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
