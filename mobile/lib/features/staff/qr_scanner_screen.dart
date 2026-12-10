import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/motion/cinema_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/form_validators.dart';
import '../../models/cinema.dart';
import '../../services/qr_scanner_service.dart';
import '../../services/staff_service.dart';
import '../../state/app_state.dart';

/// Pantalla de validación y registro de boletos QR para Empleados y Administrador.
class QrScannerScreen extends StatefulWidget {
  final bool showHistoryOnly;

  const QrScannerScreen({
    super.key,
    this.showHistoryOnly = false,
  });

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _manualFormKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  bool _scanning = false;
  bool _loadingHistory = true;
  QrScanResult? _lastResult;
  String _error = '';
  int _todayCount = 0;
  List<DigitalTicket> _recentScans = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    final service = StaffService(context.read<AppState>().apiClient);
    try {
      final res = await service.fetchRecentScans();
      if (!mounted) return;
      setState(() {
        _todayCount = res.todayCount;
        _recentScans = res.scans;
      });
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _openCameraScanner() async {
    setState(() => _error = '');
    try {
      final scanned = await QrScannerService.scanQrCode();
      if (!mounted || scanned == null || scanned.isEmpty) return;
      _codeCtrl.text = scanned;
      await _submitCode(scanned);
    } catch (err) {
      if (mounted) {
        setState(() => _error = err.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _submitCode([String? overrideCode]) async {
    if (overrideCode == null && !_manualFormKey.currentState!.validate()) {
      return;
    }
    final code = (overrideCode ?? _codeCtrl.text).trim();
    if (code.isEmpty) return;

    setState(() {
      _scanning = true;
      _error = '';
    });

    final service = StaffService(context.read<AppState>().apiClient);
    try {
      final result = await service.scanTicket(code);
      if (!mounted) return;
      if (result.valid) {
        HapticFeedback.mediumImpact();
        _codeCtrl.clear();
      } else {
        HapticFeedback.heavyImpact();
      }
      setState(() => _lastResult = result);
      await _loadHistory();
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  String _formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return 'Ahora';
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return iso;
    final hh = parsed.hour.toString().padLeft(2, '0');
    final mm = parsed.minute.toString().padLeft(2, '0');
    final dd = parsed.day.toString().padLeft(2, '0');
    final mo = parsed.month.toString().padLeft(2, '0');
    return '$dd/$mo · $hh:$mm';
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
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          if (!widget.showHistoryOnly) ...[
            // Tarjeta principal de escaneo QR
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.qr_code_scanner_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'REGISTRO EN PUERTA',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Escanea el QR del cliente para validar su entrada. El código caducará de inmediato.',
                    style: TextStyle(color: muted, fontSize: 12.5, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  if (QrScannerService.isSupported)
                    CinemaPressable(
                      onTap: _scanning ? null : _openCameraScanner,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.photo_camera_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _scanning
                                  ? 'Validando boleto…'
                                  : 'Escanear QR con cámara',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Form(
                    key: _manualFormKey,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            onFieldSubmitted: (_) => _submitCode(),
                            validator: FormValidators.ticketCode,
                            decoration: const InputDecoration(
                              labelText: 'Código manual (ej. CS123ABC)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _scanning ? null : () => _submitCode(),
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF2B2738)
                                : Colors.black87,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          child: const Text('Validar'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
            if (_lastResult != null) ...[
              const SizedBox(height: 14),
              _ScanResultCard(
                result: _lastResult!,
                formatDateTime: _formatDateTime,
              ),
            ],
            const SizedBox(height: 22),
          ],

          // Historial de accesos registrados
          Row(
            children: [
              Text(
                'Boletos registrados',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  'Hoy: $_todayCount',
                  style: const TextStyle(
                    color: Color(0xFF34D399),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_loadingHistory)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            )
          else if (_recentScans.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  Icon(Icons.qr_code_2_rounded, size: 36, color: muted),
                  const SizedBox(height: 8),
                  Text(
                    'Aún no hay boletos escaneados',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            )
          else
            for (final scan in _recentScans)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF10B981).withValues(alpha: 0.14),
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF34D399),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            scan.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${scan.code} · ${scan.venueShort} · Asientos: ${scan.seats.join(', ')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 11.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Registrado ${_formatDateTime(scan.checkedInAt)}${scan.checkedInByName != null ? ' · por ${scan.checkedInByName}' : ''}',
                            style: const TextStyle(
                              color: Color(0xFF34D399),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ScanResultCard extends StatelessWidget {
  final QrScanResult result;
  final String Function(String?) formatDateTime;

  const _ScanResultCard({
    required this.result,
    required this.formatDateTime,
  });

  @override
  Widget build(BuildContext context) {
    final isRegistered = result.status == 'registered';
    final isUsed = result.status == 'already_used';
    final accent = isRegistered
        ? const Color(0xFF10B981)
        : isUsed
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);

    final badgeText = isRegistered
        ? 'ACCESO AUTORIZADO · REGISTRADO'
        : isUsed
            ? 'BOLETO CADUCADO · YA REGISTRADO'
            : 'CÓDIGO NO VÁLIDO';

    final ticket = result.ticket;

    return CinemaReveal(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isRegistered
                      ? Icons.check_circle_rounded
                      : isUsed
                          ? Icons.warning_amber_rounded
                          : Icons.error_rounded,
                  color: accent,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: accent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              result.message,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            if (ticket != null) ...[
              const Divider(height: 18),
              Text(
                ticket.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${ticket.venueShort} · ${ticket.hall} · ${ticket.date} ${ticket.time}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                'Asientos: ${ticket.seats.join(', ')} · Cliente: ${ticket.customerEmail}',
                style: const TextStyle(fontSize: 12),
              ),
              if (result.checkedInAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Hora de registro: ${formatDateTime(result.checkedInAt)}${result.checkedInByName != null ? ' · Staff: ${result.checkedInByName}' : ''}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
