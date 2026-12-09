import 'package:material_ui/material_ui.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';

enum _ConcessionViewMode { categories, items }

/// Catálogo visual de Dulcería CIN SEVEN (solo consulta, sin compra en app):
/// Categorías con banda carmesí -> Lista de productos expandibles con detalle y precio.
class ConcessionsView extends StatefulWidget {
  final String? initialFocusProductId;

  const ConcessionsView({super.key, this.initialFocusProductId});

  @override
  State<ConcessionsView> createState() => _ConcessionsViewState();
}

class _ConcessionsViewState extends State<ConcessionsView> {
  _ConcessionViewMode _mode = _ConcessionViewMode.categories;
  String _selectedCategory = 'Combos';
  String? _expandedProductId;

  static const _menuCategories = [
    (
      'Combos',
      'assets/concessions/combo-pareja.jpg',
      'Combos para compartir y Club'
    ),
    (
      'Palomitas',
      'assets/concessions/palomitas-clasicas.jpg',
      'Recién hechas · clásica, caramelo y mantequilla'
    ),
    (
      'Bebidas',
      'assets/concessions/refresco-helado.jpg',
      'Refrescos helados y agua purificada'
    ),
    (
      'Snacks',
      'assets/concessions/nachos.jpg',
      'Nachos, hot dog clásico y chocolates'
    ),
    (
      'Coleccionables',
      'assets/concessions/palomera-dune.jpg',
      'Palomeras y vasos edición CIN SEVEN'
    ),
  ];

  @override
  void initState() {
    super.initState();
    _applyFocusIfNeeded(widget.initialFocusProductId);
  }

  @override
  void didUpdateWidget(covariant ConcessionsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFocusProductId != oldWidget.initialFocusProductId &&
        widget.initialFocusProductId != null) {
      _applyFocusIfNeeded(widget.initialFocusProductId);
    }
  }

  void _applyFocusIfNeeded(String? productId) {
    if (productId == null || productId.isEmpty) return;
    final match = concessionProducts.where((p) => p.id == productId);
    if (match.isEmpty) return;
    final product = match.first;
    _selectedCategory = product.category;
    _expandedProductId = product.id;
    _mode = _ConcessionViewMode.items;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedSwitcher(
      duration: CinemaMotion.medium,
      switchInCurve: CinemaMotion.easeOut,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        );
      },
      child: switch (_mode) {
        _ConcessionViewMode.categories => _buildCategoriesView(context, isDark),
        _ConcessionViewMode.items => _buildItemsView(context, isDark),
      },
    );
  }

  /// Vista 1: Banda vertical carmesí a la izquierda + tarjetas flotantes de categorías.
  Widget _buildCategoriesView(BuildContext context, bool isDark) {
    final surface = isDark ? const Color(0xFF14131A) : const Color(0xFFFAF9FC);
    final cardBg = isDark ? const Color(0xFF1B1923) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1E1C26);
    final textMuted = isDark ? const Color(0xFFABA7B4) : const Color(0xFF7B7785);

    return ClipRRect(
      key: const ValueKey('concessions-categories'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : AppColors.lightBorder,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 118,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFF2384F), Color(0xFFC91C38)],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DULCERÍA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Catálogo',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Text(
                          'Solo en complejo',
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < _menuCategories.length; i++)
                    Builder(builder: (context) {
                      final (catName, thumbAsset, subtitle) = _menuCategories[i];
                      final count = concessionProducts
                          .where((p) => p.category == catName)
                          .length;
                      return CinemaReveal(
                        delay: CinemaMotion.organicStagger(i),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: CinemaPressable(
                            onTap: () => setState(() {
                              _selectedCategory = catName;
                              _expandedProductId = null;
                              _mode = _ConcessionViewMode.items;
                            }),
                            pressedScale: 0.97,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.centerLeft,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(
                                    left: 26,
                                    right: 16,
                                  ),
                                  padding: const EdgeInsets.fromLTRB(
                                    56,
                                    16,
                                    26,
                                    16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.34 : 0.08,
                                        ),
                                        blurRadius: 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        catName,
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$count productos · $subtitle',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: Colors.white
                                          .withValues(alpha: isDark ? 0.2 : 0.9),
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.28,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(15.5),
                                    child: Image.asset(
                                      thumbAsset,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        color: const Color(0xFF28151C),
                                        child: const Icon(
                                          Icons.local_dining,
                                          color: Colors.white54,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: cardBg,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: isDark ? 0.35 : 0.12,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.accent,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vista 2: Productos de la categoría elegida en modo solo lectura/catálogo.
  Widget _buildItemsView(BuildContext context, bool isDark) {
    final products = concessionProducts
        .where((p) => p.category == _selectedCategory)
        .toList();
    final surface = isDark ? const Color(0xFF14131A) : const Color(0xFFFAF9FC);
    final cardBg = isDark ? const Color(0xFF1B1923) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1E1C26);
    final textMuted = isDark ? const Color(0xFFABA7B4) : const Color(0xFF7B7785);

    return ClipRRect(
      key: ValueKey('concessions-items-$_selectedCategory'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : AppColors.lightBorder,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 190,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF2384F), Color(0xFFC91C38)],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CinemaPressable(
                        onTap: () => setState(
                          () => _mode = _ConcessionViewMode.categories,
                        ),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.18),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Text(
                          '${products.length} productos',
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Catálogo\n$_selectedCategory',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (var i = 0; i < products.length; i++)
                    Builder(builder: (context) {
                      final product = products[i];
                      final expanded = _expandedProductId == product.id;

                      return CinemaReveal(
                        delay: CinemaMotion.organicStagger(i),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.centerLeft,
                            children: [
                              GestureDetector(
                                onTap: () => setState(() {
                                  _expandedProductId =
                                      expanded ? null : product.id;
                                }),
                                child: AnimatedContainer(
                                  duration: CinemaMotion.medium,
                                  curve: CinemaMotion.easeOut,
                                  margin: const EdgeInsets.only(
                                    left: 26,
                                    right: 4,
                                  ),
                                  padding: const EdgeInsets.fromLTRB(
                                    58,
                                    15,
                                    16,
                                    15,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(18),
                                    border: expanded
                                        ? Border.all(
                                            color: AppColors.accent
                                                .withValues(alpha: 0.55),
                                          )
                                        : null,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.38 : 0.1,
                                        ),
                                        blurRadius: expanded ? 24 : 16,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: product.accent
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              product.tag,
                                              style: TextStyle(
                                                color: isDark
                                                    ? Color.lerp(
                                                        product.accent,
                                                        Colors.white,
                                                        0.4,
                                                      )
                                                    : product.accent,
                                                fontSize: 8,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            '\$${product.price} MXN',
                                            style: const TextStyle(
                                              color: AppColors.accent,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        product.name,
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        product.description,
                                        maxLines: expanded ? 5 : 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textMuted,
                                          fontSize: 11,
                                          height: 1.45,
                                        ),
                                      ),
                                      AnimatedSize(
                                        duration: CinemaMotion.medium,
                                        curve: CinemaMotion.easeOut,
                                        child: expanded
                                            ? Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 10,
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.storefront_outlined,
                                                      size: 13,
                                                      color: AppColors.accent,
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Expanded(
                                                      child: Text(
                                                        'Disponible directamente en la dulcería de tu complejo CIN SEVEN',
                                                        style: TextStyle(
                                                          color: textMuted,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Foto del producto sobresaliendo a la izquierda
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                      alpha: isDark ? 0.2 : 0.9,
                                    ),
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.28),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(15.5),
                                  child: (product.imageAsset != null &&
                                          product.imageAsset!.isNotEmpty)
                                      ? Image.asset(
                                          product.imageAsset!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Container(
                                            color: const Color(0xFF28151C),
                                            child: const Icon(
                                              Icons.local_dining,
                                              color: Colors.white54,
                                            ),
                                          ),
                                        )
                                      : Container(
                                          color: const Color(0xFF28151C),
                                          child: const Icon(
                                            Icons.local_dining,
                                            color: Colors.white54,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
