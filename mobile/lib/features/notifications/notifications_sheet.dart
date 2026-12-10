import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/cinema_features_service.dart';
import '../../state/app_state.dart';

Future<void> showNotificationsSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _NotificationsSheet(),
  );
}

class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet();

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  List<CinemaNotificationItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = context.read<AppState>().authUser;
    if (user == null || user.profile?.preferences?['notificationsEnabled'] == false) {
      if (mounted) setState(() { _items = []; _loading = false; });
      return;
    }
    final service = CinemaFeaturesService(context.read<AppState>().apiClient);
    try {
      final list = await service.fetchNotifications();
      if (mounted) setState(() => _items = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppState>().isDark;
    final bg = isDark ? const Color(0xFF14131A) : const Color(0xFFFBFAFF);
    final cardBg = isDark ? const Color(0xFF1C1A24) : Colors.white;
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFA79FAC) : AppColors.lightMuted;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_outlined,
                  size: 18, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                'Notificaciones',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: ink, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppColors.accent),
            )
          else if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No tienes notificaciones por ahora.',
                style: TextStyle(color: muted),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final n = _items[i];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: n.isRead
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: n.isRead ? null : () async {
                        try {
                          await CinemaFeaturesService(context.read<AppState>().apiClient).markNotificationRead(n.id);
                          if (mounted) setState(() { _items[i] = CinemaNotificationItem(id: n.id, title: n.title, message: n.message, kind: n.kind, isRead: true); });
                        } catch (_) {}
                      },
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.title,
                          style: TextStyle(
                            color: ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          n.message,
                          style: TextStyle(color: muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
