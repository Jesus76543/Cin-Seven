export interface RenderedEmail {
  subject: string
  text: string
  html: string
}

function escapeHtml(value: string | number | null | undefined): string {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;')
}

function renderCinSevenLayout(params: {
  eyebrow: string
  heading: string
  subtitle: string
  bodyHtml: string
  footerNote?: string
}): string {
  const footerNote =
    params.footerNote ??
    'Este correo fue enviado automáticamente por CIN SEVEN. Por favor no respondas a esta dirección.'

  return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>${escapeHtml(params.heading)}</title>
</head>
<body style="margin:0;padding:0;background-color:#0b0a12;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#f5f2fa;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#0b0a12;padding:28px 14px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px;background-color:#151321;border-radius:18px;overflow:hidden;border:1px solid #2b2640;">
          <!-- Cinta superior cinematográfica -->
          <tr>
            <td style="height:5px;background:linear-gradient(90deg,#e52d4c,#ff679b,#9c4df4);font-size:0;line-height:0;">&nbsp;</td>
          </tr>
          <!-- Header -->
          <tr>
            <td style="padding:26px 28px 18px 28px;border-bottom:1px solid #252138;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                <tr>
                  <td>
                    <span style="font-size:18px;font-weight:900;letter-spacing:2.4px;color:#ffffff;">CIN </span><span style="font-size:18px;font-weight:900;letter-spacing:2.4px;color:#e52d4c;">SEVEN</span>
                  </td>
                  <td align="right" style="font-size:10px;font-weight:700;letter-spacing:1.6px;color:#ff8599;text-transform:uppercase;">
                    ${escapeHtml(params.eyebrow)}
                  </td>
                </tr>
              </table>
              <h1 style="margin:18px 0 6px 0;font-size:24px;line-height:1.25;font-weight:800;color:#ffffff;">
                ${escapeHtml(params.heading)}
              </h1>
              <p style="margin:0;font-size:13.5px;line-height:1.5;color:#b8afc9;">
                ${escapeHtml(params.subtitle)}
              </p>
            </td>
          </tr>
          <!-- Contenido -->
          <tr>
            <td style="padding:24px 28px;">
              ${params.bodyHtml}
            </td>
          </tr>
          <!-- Footer -->
          <tr>
            <td style="padding:18px 28px 24px 28px;background-color:#100e19;border-top:1px solid #252138;">
              <p style="margin:0 0 6px 0;font-size:11px;line-height:1.5;color:#857b99;">
                ${escapeHtml(footerNote)}
              </p>
              <p style="margin:0;font-size:10px;letter-spacing:1.2px;color:#5c5370;text-transform:uppercase;">
                © ${new Date().getFullYear()} CIN SEVEN · EXPERIENCIA DE CINE DIGITAL
              </p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`
}

export function ticketConfirmationEmail(ticket: {
  title: string
  poster?: string | null
  date: string
  time: string
  venue: string
  venueAddress?: string
  hall: string
  format?: string
  seats: string[]
  total: number
  code: string
  paymentReference?: string
}): RenderedEmail {
  const seatsText = ticket.seats.join(', ')
  const posterUrl = ticket.poster
    ? `https://image.tmdb.org/t/p/w342${ticket.poster}`
    : ''
  const qrImgUrl = `https://api.qrserver.com/v1/create-qr-code/?size=180x180&margin=6&data=${encodeURIComponent(ticket.code)}`

  const seatPills = ticket.seats
    .map(
      (seat) =>
        `<span style="display:inline-block;padding:4px 10px;margin:2px 4px 2px 0;border-radius:999px;background-color:#2c1830;border:1px solid #e52d4c;color:#ff9eb0;font-size:12px;font-weight:800;">${escapeHtml(seat)}</span>`
    )
    .join('')

  const bodyHtml = `
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#1c182c;border-radius:14px;border:1px solid #30294a;overflow:hidden;">
      <tr>
        ${
          posterUrl
            ? `<td width="110" valign="top" style="padding:14px 0 14px 14px;">
                <img src="${escapeHtml(posterUrl)}" alt="${escapeHtml(ticket.title)}" width="96" style="display:block;border-radius:10px;border:1px solid #3c345c;" />
              </td>`
            : ''
        }
        <td valign="top" style="padding:16px;">
          <div style="font-size:11px;font-weight:700;letter-spacing:1.2px;color:#ff8599;text-transform:uppercase;margin-bottom:4px;">
            ${escapeHtml(ticket.format || 'FUNCIÓN CIN SEVEN')}
          </div>
          <div style="font-size:19px;font-weight:800;color:#ffffff;line-height:1.25;margin-bottom:10px;">
            ${escapeHtml(ticket.title)}
          </div>
          <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="font-size:13px;color:#d6cde8;">
            <tr>
              <td style="padding:3px 0;color:#9b90b3;width:86px;">Fecha</td>
              <td style="padding:3px 0;font-weight:700;color:#ffffff;">${escapeHtml(ticket.date)} · ${escapeHtml(ticket.time)}</td>
            </tr>
            <tr>
              <td style="padding:3px 0;color:#9b90b3;">Complejo</td>
              <td style="padding:3px 0;font-weight:700;color:#ffffff;">${escapeHtml(ticket.venue)}</td>
            </tr>
            <tr>
              <td style="padding:3px 0;color:#9b90b3;">Sala</td>
              <td style="padding:3px 0;font-weight:700;color:#ffffff;">${escapeHtml(ticket.hall)}</td>
            </tr>
            <tr>
              <td style="padding:4px 0;color:#9b90b3;vertical-align:top;">Butacas</td>
              <td style="padding:4px 0;">${seatPills}</td>
            </tr>
          </table>
        </td>
      </tr>
    </table>

    <!-- Sección QR + Código -->
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="margin-top:18px;background:linear-gradient(135deg,#21173d,#181229);border-radius:14px;border:1px dashed #4a3d73;">
      <tr>
        <td align="center" style="padding:20px;">
          <div style="display:inline-block;background-color:#ffffff;padding:10px;border-radius:12px;">
            <img src="${qrImgUrl}" alt="QR ${escapeHtml(ticket.code)}" width="150" height="150" style="display:block;" />
          </div>
          <div style="margin-top:12px;font-size:10px;font-weight:700;letter-spacing:1.8px;color:#b8acd4;text-transform:uppercase;">
            CÓDIGO DE ACCESO ÚNICO
          </div>
          <div style="margin-top:4px;font-size:22px;font-weight:900;letter-spacing:3px;color:#ffffff;">
            ${escapeHtml(ticket.code)}
          </div>
          <p style="margin:8px 0 0 0;font-size:12px;color:#b8afc9;">
            Muestra este QR (o tu app CIN SEVEN) al personal en puerta. Caduca automáticamente al escanearse.
          </p>
        </td>
      </tr>
    </table>

    <!-- Resumen de pago -->
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="margin-top:16px;font-size:12.5px;color:#b8afc9;">
      <tr>
        <td style="padding:6px 0;border-bottom:1px solid #252138;">Total pagado</td>
        <td align="right" style="padding:6px 0;border-bottom:1px solid #252138;font-weight:800;color:#ffffff;">$${escapeHtml(ticket.total)} MXN</td>
      </tr>
      ${
        ticket.paymentReference
          ? `<tr>
              <td style="padding:6px 0;border-bottom:1px solid #252138;">Referencia</td>
              <td align="right" style="padding:6px 0;border-bottom:1px solid #252138;font-weight:600;color:#d6cde8;">${escapeHtml(ticket.paymentReference)}</td>
            </tr>`
          : ''
      }
      ${
        ticket.venueAddress
          ? `<tr>
              <td style="padding:6px 0;">Dirección</td>
              <td align="right" style="padding:6px 0;color:#d6cde8;">${escapeHtml(ticket.venueAddress)}</td>
            </tr>`
          : ''
      }
    </table>
  `

  return {
    subject: `🎟️ Tus boletos CIN SEVEN · ${ticket.title} (${ticket.date} ${ticket.time})`,
    text: `¡Tu función en CIN SEVEN está confirmada!\n\nPelícula: ${ticket.title}\nFecha y hora: ${ticket.date} · ${ticket.time}\nComplejo: ${ticket.venue} · ${ticket.hall}\nAsientos: ${seatsText}\nTotal: $${ticket.total} MXN\nCódigo de boleto: ${ticket.code}${ticket.paymentReference ? `\nReferencia: ${ticket.paymentReference}` : ''}\n\nPresenta el código QR en tu app CIN SEVEN al llegar a la sala.`,
    html: renderCinSevenLayout({
      eyebrow: 'BOLETO DIGITAL',
      heading: '¡Tu noche de cine está lista!',
      subtitle: 'Aquí tienes tu pase digital con código QR listo para escanear en puerta.',
      bodyHtml,
    }),
  }
}

export function employeeInvitationEmail(params: {
  email: string
  promoted?: boolean
}): RenderedEmail {
  const promoted = Boolean(params.promoted)
  const bodyHtml = promoted
    ? `
      <div style="background-color:#132a24;border:1px solid #10b981;border-radius:12px;padding:18px;margin-bottom:16px;">
        <div style="font-size:11px;font-weight:800;letter-spacing:1.4px;color:#34d399;text-transform:uppercase;margin-bottom:6px;">
          ACCESO DE EMPLEADO ACTIVADO
        </div>
        <p style="margin:0;font-size:14px;line-height:1.5;color:#e6fff7;">
          Tu cuenta <strong>${escapeHtml(params.email)}</strong> ahora cuenta con permisos de <strong>Empleado CIN SEVEN</strong>.
        </p>
      </div>
      <p style="margin:0;font-size:13.5px;line-height:1.6;color:#d6cde8;">
        Cierra sesión y vuelve a entrar en la app <strong>CIN SEVEN</strong> para acceder al <strong>Escáner QR</strong> y al historial de boletos registrados en puerta.
      </p>
    `
    : `
      <div style="background-color:#1e1933;border:1px solid #3c3266;border-radius:12px;padding:18px;margin-bottom:18px;">
        <div style="font-size:11px;font-weight:800;letter-spacing:1.4px;color:#ff8599;text-transform:uppercase;margin-bottom:6px;">
          CORREO AUTORIZADO
        </div>
        <div style="font-size:16px;font-weight:800;color:#ffffff;">
          ${escapeHtml(params.email)}
        </div>
      </div>

      <p style="margin:0 0 12px 0;font-size:13.5px;font-weight:700;color:#ffffff;">
        Sigue estos 3 pasos para activar tu cuenta de empleado:
      </p>
      <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="font-size:13px;color:#d6cde8;">
        <tr>
          <td width="28" valign="top" style="padding:6px 0;font-weight:800;color:#e52d4c;">1.</td>
          <td style="padding:6px 0;">Abre la app móvil de <strong>CIN SEVEN</strong> y toca el ícono de cuenta.</td>
        </tr>
        <tr>
          <td width="28" valign="top" style="padding:6px 0;font-weight:800;color:#e52d4c;">2.</td>
          <td style="padding:6px 0;">Selecciona <strong>Crear cuenta</strong> e ingresa exactamente este correo: <strong>${escapeHtml(params.email)}</strong>.</td>
        </tr>
        <tr>
          <td width="28" valign="top" style="padding:6px 0;font-weight:800;color:#e52d4c;">3.</td>
          <td style="padding:6px 0;">Completa tu nombre y contraseña. Tu cuenta se activará automáticamente con acceso al <strong>Escáner QR de boletos</strong>.</td>
        </tr>
      </table>
    `

  return {
    subject: promoted
      ? '🎬 Tu cuenta ahora es Empleado · CIN SEVEN'
      : '🎬 Invitación de Empleado · Completa tu registro en CIN SEVEN',
    text: promoted
      ? `¡Bienvenido al equipo de CIN SEVEN!\n\nTu cuenta (${params.email}) ahora tiene rol de Empleado. Inicia sesión en la app para usar el Escáner QR.`
      : `¡Bienvenido al equipo de CIN SEVEN!\n\nTu correo (${params.email}) ha sido autorizado como empleado.\n1. Abre la app CIN SEVEN.\n2. Selecciona "Crear cuenta" con este correo.\n3. Completa tu nombre y contraseña para activar el Escáner QR.`,
    html: renderCinSevenLayout({
      eyebrow: 'EQUIPO CIN SEVEN',
      heading: promoted ? '¡Bienvenido al equipo!' : 'Has sido dado de alta como empleado',
      subtitle: promoted
        ? 'Un administrador activó tus herramientas de operación en puerta.'
        : 'Un administrador autorizó tu correo. Solo falta que completes tus datos en la app.',
      bodyHtml,
    }),
  }
}

export function welcomeUserEmail(params: {
  displayName: string
  email: string
}): RenderedEmail {
  const bodyHtml = `
    <p style="margin:0 0 14px 0;font-size:14px;line-height:1.6;color:#d6cde8;">
      Hola <strong>${escapeHtml(params.displayName)}</strong>, tu cuenta (<strong>${escapeHtml(params.email)}</strong>) ya está lista para disfrutar la experiencia completa de <strong>CIN SEVEN</strong>.
    </p>
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#1c182c;border-radius:12px;border:1px solid #2f2847;padding:14px;">
      <tr>
        <td style="padding:8px 10px;font-size:13px;color:#e8e1f5;">
          <strong style="color:#ff8599;">• Sala 3D Interactiva:</strong> explora tu butaca con control táctil o giroscopio antes de reservar.
        </td>
      </tr>
      <tr>
        <td style="padding:8px 10px;font-size:13px;color:#e8e1f5;">
          <strong style="color:#ff8599;">• Boletos Móviles con QR:</strong> tus entradas sincronizadas en tu cuenta y en el widget de inicio.
        </td>
      </tr>
      <tr>
        <td style="padding:8px 10px;font-size:13px;color:#e8e1f5;">
          <strong style="color:#ff8599;">• Cartelera, Preventas y Eventos:</strong> guarda favoritos, deja reseñas y recibe alertas.
        </td>
      </tr>
    </table>
  `

  return {
    subject: `🎬 Bienvenido a CIN SEVEN, ${params.displayName}`,
    text: `¡Hola ${params.displayName}!\n\nTu cuenta en CIN SEVEN (${params.email}) ya está activa. Explora cartelera, reserva tus asientos en 3D y lleva tus boletos QR siempre contigo.`,
    html: renderCinSevenLayout({
      eyebrow: 'BIENVENIDA',
      heading: `¡Bienvenido, ${params.displayName}!`,
      subtitle: 'Las luces se apagan y comienza tu próxima historia en CIN SEVEN.',
      bodyHtml,
    }),
  }
}

export function ticketCheckedInEmail(params: {
  title: string
  venue: string
  hall: string
  seats: string[]
  code: string
  checkedInByName?: string | null
}): RenderedEmail {
  const bodyHtml = `
    <div style="background-color:#132a24;border:1px solid #10b981;border-radius:12px;padding:16px;margin-bottom:16px;">
      <div style="font-size:11px;font-weight:800;letter-spacing:1.4px;color:#34d399;text-transform:uppercase;margin-bottom:4px;">
        ENTRADA REGISTRADA · QR CADUCADO
      </div>
      <div style="font-size:17px;font-weight:800;color:#ffffff;">
        ${escapeHtml(params.title)}
      </div>
      <p style="margin:6px 0 0 0;font-size:13px;color:#c9f7e7;">
        ${escapeHtml(params.venue)} · ${escapeHtml(params.hall)} · Asientos: <strong>${escapeHtml(params.seats.join(', '))}</strong>
      </p>
    </div>
    <p style="margin:0;font-size:13px;line-height:1.5;color:#b8afc9;">
      Tu código <strong>${escapeHtml(params.code)}</strong> fue validado correctamente en puerta${params.checkedInByName ? ` por ${escapeHtml(params.checkedInByName)}` : ''} y ya quedó marcado como usado. ¡Disfruta la función!
    </p>
  `

  return {
    subject: `✅ Acceso registrado · ¡Disfruta ${params.title}!`,
    text: `Tu entrada para ${params.title} (${params.venue} · ${params.hall} · Asientos: ${params.seats.join(', ')}) con código ${params.code} fue registrada correctamente en puerta. ¡Disfruta la función!`,
    html: renderCinSevenLayout({
      eyebrow: 'ACCESO VALIDADO',
      heading: '¡Disfruta la función!',
      subtitle: 'Tu código QR fue escaneado en puerta y caducó automáticamente.',
      bodyHtml,
    }),
  }
}
