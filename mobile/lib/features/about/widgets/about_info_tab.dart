import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/motion/cinema_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import '../../../state/app_state.dart';
import '../../../widgets/cin_seven_logo.dart';

class AboutInfoTab extends StatelessWidget {
  final VoidCallback onExploreCatalog;

  const AboutInfoTab({super.key, required this.onExploreCatalog});

  Future<void> _editDisplayName(BuildContext context, AppState appState) async {
    final formKey = GlobalKey<FormState>();
    final controller =
        TextEditingController(text: appState.authUser?.displayName ?? '');
    var notificationsEnabled =
        appState.authUser?.profile?.preferences?['notificationsEnabled'] !=
            false;

    final result = await showDialog<({String name, bool notifications})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Editar perfil'),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: controller,
                  autofocus: true,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  decoration:
                      const InputDecoration(labelText: 'Nombre para mostrar'),
                  validator: FormValidators.displayName,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Recibir notificaciones'),
                  value: notificationsEnabled,
                  onChanged: (value) =>
                      refresh(() => notificationsEnabled = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                Navigator.pop(dialogContext, (
                  name: controller.text.trim(),
                  notifications: notificationsEnabled,
                ));
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (!context.mounted || result == null) return;
    try {
      await appState.updateProfile(
        result.name,
        preferences: {'notificationsEnabled': result.notifications},
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil actualizado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isDark = appState.isDark;
    final cardBg = isDark ? const Color(0xFF121217) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;

    return ListView(
      key: const ValueKey('mycinema-about'),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 36),
      children: [
        if (appState.authUser != null) ...[
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(appState.authUser!.initial)),
              title: Text(appState.authUser!.displayName),
              subtitle: Text(appState.authUser!.email),
              trailing: IconButton(
                tooltip: 'Editar perfil',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editDisplayName(context, appState),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        CinemaReveal(
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF1A1216), Color(0xFF09090B)]
                    : const [Colors.white, Color(0xFFF4F2F6)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CinSevenMark(size: 48),
                const SizedBox(height: 18),
                const Text(
                  'MÁS QUE UNA PELÍCULA',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  const TextSpan(
                    text: 'Un lugar para\n',
                    children: [
                      TextSpan(
                        text: 'vivir historias.',
                        style: TextStyle(color: AppColors.accent),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 34,
                        height: 1.05,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'CIN SEVEN reúne películas, series y la emoción de una noche de cine en una sola experiencia. Descubre algo nuevo, prepara tus boletos y disfruta cada función a tu manera.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        height: 1.7,
                      ),
                ),
                const SizedBox(height: 18),
                CinemaPressable(
                  onTap: onExploreCatalog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: Color(0xFF111111),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Explorar catálogo',
                          style: TextStyle(
                            color: Color(0xFF111111),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        CinemaReveal(
          delay: CinemaMotion.organicStagger(1),
          child: _AboutPillar(
            kicker: '01 / DESCUBRE',
            title: 'Historias para cada momento',
            description:
                'Explora una selección de películas y series con información, géneros y avances.',
            borderColor: borderColor,
            backgroundColor: cardBg,
          ),
        ),
        const SizedBox(height: 12),
        CinemaReveal(
          delay: CinemaMotion.organicStagger(2),
          child: _AboutPillar(
            kicker: '02 / DISFRUTA',
            title: 'La experiencia del cine',
            description:
                'Elige funciones, selecciona butacas en perspectiva 3D y arma tu combo para la próxima salida.',
            borderColor: borderColor,
            backgroundColor: cardBg,
          ),
        ),
        const SizedBox(height: 12),
        CinemaReveal(
          delay: CinemaMotion.organicStagger(3),
          child: _AboutPillar(
            kicker: '03 / A TU MANERA',
            title: 'Tu espacio personal',
            description:
                'Guarda tus favoritos y encuentra rápido lo que quieres ver.',
            borderColor: borderColor,
            backgroundColor: cardBg,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'APARIENCIA',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.accent,
                    ),
              ),
              const SizedBox(height: 10),
              CinemaSegmentedToggle(
                leftLabel: 'Modo oscuro',
                rightLabel: 'Modo claro',
                leftIcon: Icons.dark_mode_outlined,
                rightIcon: Icons.wb_sunny_outlined,
                isRightSelected: !isDark,
                onChanged: (wantsLight) {
                  if (wantsLight == isDark) appState.toggleTheme();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const CinSevenLogo(width: 105, height: 30),
            const Spacer(),
            Text(
              'Metadatos e imágenes · © TMDB',
              style:
                  Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Los metadatos e imágenes del catálogo son de TMDB. CIN SEVEN no está respaldado ni certificado por TMDB.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
        ),
      ],
    );
  }
}

class _AboutPillar extends StatelessWidget {
  final String kicker;
  final String title;
  final String description;
  final Color borderColor;
  final Color backgroundColor;

  const _AboutPillar({
    required this.kicker,
    required this.title,
    required this.description,
    required this.borderColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kicker,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 5),
          Text(
            description,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}
