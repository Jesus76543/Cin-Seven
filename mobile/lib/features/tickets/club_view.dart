import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../auth/auth_sheet.dart';

class ClubView extends StatefulWidget {
  final void Function(String comboId) onOpenConcessionsForCombo;

  const ClubView({super.key, required this.onOpenConcessionsForCombo});

  @override
  State<ClubView> createState() => _ClubViewState();
}

class _ClubViewState extends State<ClubView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holoController;

  @override
  void initState() {
    super.initState();
    _holoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CinemaMotion.reducedMotion(context)) {
      _holoController.stop();
      _holoController.value = 0;
    } else if (!_holoController.isAnimating) {
      _holoController.repeat();
    }
  }

  @override
  void dispose() {
    _holoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().authUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;
    final cardBg = isDark ? const Color(0xFF141218) : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'CIN SEVEN · CLUB',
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
            text: 'Tu cine viene\n',
            children: [
              TextSpan(
                text: 'con beneficios.',
                style: TextStyle(color: AppColors.accent),
              ),
            ],
          ),
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontSize: 32, height: 1.05),
        ),
        const SizedBox(height: 8),
        Text(
          'Únete al club de quienes siempre tienen un buen plan para la función.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.45),
                  ),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF28111A),
                      Color(0xFF14111A),
                      Color(0xFF0E0E15),
                    ],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x45F2384F),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'MEMBRESÍA CIN SEVEN',
                            style: TextStyle(
                              color: Color(0xFFFF8893),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            user?.displayName ?? user?.email ?? 'Invitado',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user != null
                                ? 'MIEMBRO · NIVEL ESTRELLA'
                                : 'INICIA SESIÓN PARA ACTIVAR TUS BENEFICIOS',
                            style: const TextStyle(
                              color: Color(0xFFC5BFC8),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'C7',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
              ),
              if (!CinemaMotion.reducedMotion(context))
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _holoController,
                      builder: (_, _) {
                        final raw = _holoController.value;
                        if (raw > 0.36) return const SizedBox.shrink();
                        final t = raw / 0.36;
                        final pos = -1.6 + t * 3.2;
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(pos - 0.5, -1.0),
                              end: Alignment(pos + 0.5, 1.0),
                              colors: [
                                Colors.transparent,
                                const Color(0xFFFF98A6).withValues(alpha: 0.16),
                                Colors.transparent,
                              ],
                              stops: const [0.35, 0.5, 0.65],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final perk in const [
          (
            '01',
            'Combos exclusivos',
            'Precios especiales en combos seleccionados para miembros.'
          ),
          (
            '02',
            'Promociones antes que nadie',
            'Entérate primero de preventas, funciones y promociones.'
          ),
          (
            '03',
            'Beneficios de cumpleaños',
            'Una sorpresa especial para celebrar tu mes de cine.'
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    perk.$1,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          perk.$2,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          perk.$3,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        const Text(
          'SOLO PARA MIEMBROS',
          style: TextStyle(
            color: AppColors.accent,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Combos Club',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Promociones de demostración que puedes agregar al pedido de dulcería.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        for (final combo in const [
          (
            'club-duo',
            'Dúo Club',
            'Palomitas grandes y dos refrescos',
            169,
            199,
            '🍿'
          ),
          (
            'club-maraton',
            'Maratón Club',
            'Dos palomitas, nachos y cuatro bebidas',
            319,
            359,
            '🎬'
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(combo.$6, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PRECIO CLUB',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                            ),
                            Text(
                              combo.$2,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    combo.$3,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: '\$${combo.$4} ',
                          children: [
                            TextSpan(
                              text: '\$${combo.$5}',
                              style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                                color: Color(0xFF8E8A94),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const TextSpan(text: ' MXN'),
                          ],
                        ),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      CinemaPressable(
                        onTap: () => widget.onOpenConcessionsForCombo(combo.$1),
                        child: FilledButton(
                          onPressed: () =>
                              widget.onOpenConcessionsForCombo(combo.$1),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: const Color(0xFF111111),
                          ),
                          child: const Text(
                            'Ver dulcería',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (user == null) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => showAuthSheet(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: const Color(0xFF111111),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              'Inicia sesión para unirte al club',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }
}
