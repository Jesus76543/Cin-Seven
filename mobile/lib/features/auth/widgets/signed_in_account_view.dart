import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/user.dart';

/// Vista de cuenta activa cuando el usuario ya inició sesión.
class SignedInAccountView extends StatelessWidget {
  final AuthUser user;
  final bool isDark;
  final bool busy;
  final VoidCallback onSignOut;

  const SignedInAccountView({
    super.key,
    required this.user,
    required this.isDark,
    required this.busy,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              user.roleLabel,
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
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
        OutlinedButton.icon(
          onPressed: busy ? null : onSignOut,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Cerrar sesión'),
          style: OutlinedButton.styleFrom(
            foregroundColor: isDark ? Colors.white : AppColors.lightAccent,
            side: BorderSide(
              color: AppColors.accent.withValues(alpha: 0.45),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }
}
