import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import 'cinema_3d_math.dart';

class Cinema3DHudButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  final Widget child;

  const Cinema3DHudButton({
    super.key,
    required this.active,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xCC8A182B) : const Color(0xB808080C),
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: active
                  ? AppColors.accent.withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.16),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class AccessibleSeatChip extends StatelessWidget {
  final String id;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  const AccessibleSeatChip({
    super.key,
    required this.id,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        constraints: const BoxConstraints(minWidth: 36),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: selected
              ? const Color(0xFFBD2335)
              : (disabled
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFF21191E)),
          border: Border.all(
            color: selected
                ? const Color(0xFFFF5262)
                : Colors.white.withValues(alpha: 0.17),
          ),
        ),
        child: Text(
          id,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: disabled
                ? Colors.white30
                : (selected ? Colors.white : const Color(0xFFE0D9E2)),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class Cinema3DCameraBar extends StatelessWidget {
  final CameraPreset activePreset;
  final bool isPov;
  final bool gyroEnabled;
  final ValueChanged<CameraPreset> onSelectPreset;

  const Cinema3DCameraBar({
    super.key,
    required this.activePreset,
    required this.isPov,
    required this.gyroEnabled,
    required this.onSelectPreset,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xC408080C),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final preset in const [
                (CameraPreset.overview, 'Sala'),
                (CameraPreset.screen, 'Pantalla'),
                (CameraPreset.aisle, 'Pasillo'),
                (CameraPreset.seats, 'Butacas'),
              ])
                GestureDetector(
                  onTap: () => onSelectPreset(preset.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: !isPov && activePreset == preset.$1
                          ? AppColors.accent.withValues(alpha: 0.34)
                          : Colors.transparent,
                      border: Border.all(
                        color: !isPov && activePreset == preset.$1
                            ? AppColors.accent.withValues(alpha: 0.65)
                            : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      preset.$2,
                      style: TextStyle(
                        color: !isPov && activePreset == preset.$1
                            ? Colors.white
                            : const Color(0xFFD7CBD0),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xB808080C),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            gyroEnabled
                ? (isPov ? 'MUEVE EL TELÉFONO · POV' : 'MUEVE EL TELÉFONO · 3D')
                : (isPov ? 'ARRASTRA PARA MIRAR' : 'GIRA 3D · PELLIZCA'),
            style: const TextStyle(
              color: Color(0xFFC5B9BE),
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}
