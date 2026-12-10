import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/form_validators.dart';
import '../../services/staff_service.dart';
import '../../state/app_state.dart';

/// Vista de administración para dar de alta empleados por correo electrónico
/// y consultar invitaciones pendientes o cuentas activas de staff.
class AdminEmployeesView extends StatefulWidget {
  const AdminEmployeesView({super.key});

  @override
  State<AdminEmployeesView> createState() => _AdminEmployeesViewState();
}

class _AdminEmployeesViewState extends State<AdminEmployeesView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  String _error = '';
  EmployeeDirectory _directory = const EmployeeDirectory(
    employees: [],
    pendingInvitations: [],
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final service = StaffService(context.read<AppState>().apiClient);
    try {
      final dir = await service.fetchEmployees();
      if (mounted) setState(() => _directory = dir);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _invite() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim().toLowerCase();

    setState(() {
      _submitting = true;
      _error = '';
    });

    final service = StaffService(context.read<AppState>().apiClient);
    try {
      final res = await service.inviteEmployee(email);
      if (!mounted) return;
      _emailCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message)),
      );
      await _load();
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _revoke(int id, {required bool isInvitation, required String email}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isInvitation ? 'Cancelar invitación' : 'Revocar empleado'),
        content: Text(
          isInvitation
              ? '¿Deseas cancelar la invitación de $email?'
              : '¿Quitar permisos de empleado a $email? Volverá a ser cliente normal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final service = StaffService(context.read<AppState>().apiClient);
    try {
      await service.removeEmployee(id, isInvitation: isInvitation);
      await _load();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppState>().isDark;
    final cardBg = isDark ? const Color(0xFF17161F) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;
    final muted = isDark ? const Color(0xFFA79FAC) : AppColors.lightMuted;

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.badge_outlined, color: AppColors.accent, size: 19),
                    SizedBox(width: 8),
                    Text(
                      'ALTA DE EMPLEADO POR CORREO',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Solo ingresa el correo del empleado. Al registrarse en CIN SEVEN con ese correo, él completará su nombre y contraseña.',
                  style: TextStyle(color: muted, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    onFieldSubmitted: (_) => _invite(),
                    validator: FormValidators.email,
                    decoration: const InputDecoration(
                      labelText: 'Correo del empleado',
                      hintText: 'empleado@cinseven.app',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _submitting ? null : _invite,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: Text(
                    _submitting ? 'Autorizando…' : 'Autorizar empleado',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            )
          else ...[
            Text(
              'Pendientes de registro (${_directory.pendingInvitations.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            if (_directory.pendingInvitations.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'No hay invitaciones pendientes.',
                  style: TextStyle(color: muted, fontSize: 12.5),
                ),
              )
            else
              for (final inv in _directory.pendingInvitations)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.mark_email_unread_outlined,
                      color: Color(0xFFF59E0B),
                    ),
                    title: Text(inv.email, style: const TextStyle(fontSize: 13.5)),
                    subtitle: const Text(
                      'PENDIENTE · Esperando que complete sus datos',
                      style: TextStyle(
                        color: Color(0xFFF59E0B),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                      onPressed: () => _revoke(
                        inv.id,
                        isInvitation: true,
                        email: inv.email,
                      ),
                    ),
                  ),
                ),
            const SizedBox(height: 14),
            Text(
              'Empleados activos (${_directory.employees.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            if (_directory.employees.isEmpty)
              Text(
                'Aún no hay empleados registrados.',
                style: TextStyle(color: muted, fontSize: 12.5),
              )
            else
              for (final emp in _directory.employees)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.verified_user_rounded,
                      color: Color(0xFF34D399),
                    ),
                    title: Text(
                      emp.displayName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${emp.email} · EMPLEADO ACTIVO',
                      style: TextStyle(color: muted, fontSize: 11.5),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.person_remove_outlined,
                          color: AppColors.accent),
                      onPressed: () => _revoke(
                        emp.id,
                        isInvitation: false,
                        email: emp.email,
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
