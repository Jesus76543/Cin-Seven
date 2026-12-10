import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/cinema.dart';
import '../../../widgets/ticket_carousel.dart';

class BookingConfirmationStep extends StatelessWidget {
  final DigitalTicket ticket;
  final String customerEmail;
  final bool isDark;
  final VoidCallback onResendEmail;
  final VoidCallback onDone;

  const BookingConfirmationStep({
    super.key,
    required this.ticket,
    required this.customerEmail,
    required this.isDark,
    required this.onResendEmail,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final ink = isDark ? Colors.white : AppColors.lightText;
    final muted = isDark ? const Color(0xFFAAA4B0) : AppColors.lightMuted;
    final statusText = switch (ticket.emailStatus) {
      'sending' => 'Enviando boleto por correo…',
      'sent' => 'Boleto enviado a $customerEmail',
      _ =>
        'No se pudo enviar el correo: ${ticket.emailError ?? 'revisa la configuración del servidor'}',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        children: [
          const Text(
            'BOLETO LISTO',
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '¡Tu noche de cine está lista!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: ink),
          ),
          const SizedBox(height: 6),
          Text(
            'Pago de prueba aprobado por \$${ticket.total} MXN. Referencia ${ticket.payment.reference}. No se realizó ningún cargo.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            statusText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? const Color(0xFFFFB4BF) : AppColors.accent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (ticket.emailStatus == 'failed') ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onResendEmail,
              child: const Text('Reintentar envío'),
            ),
          ],
          const SizedBox(height: 14),
          TicketCarousel(tickets: [ticket], darkStage: isDark),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onDone,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text(
                'Volver a taquilla',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
