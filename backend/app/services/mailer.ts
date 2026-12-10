import nodemailer from 'nodemailer'

export interface SendMailOptions {
  to: string
  subject: string
  text: string
  html?: string
}

export function isMailerConfigured(): boolean {
  const { MAIL_HOST, MAIL_PORT, MAIL_USER, MAIL_PASS } = process.env
  return Boolean(
    MAIL_HOST?.trim() &&
      MAIL_PORT?.trim() &&
      MAIL_USER?.trim() &&
      MAIL_PASS?.trim() &&
      !MAIL_PASS.includes('PEGA_AQUI')
  )
}

export async function sendCinSevenEmail(options: SendMailOptions): Promise<void> {
  const { MAIL_HOST, MAIL_PORT, MAIL_USER, MAIL_PASS, MAIL_SECURE } = process.env
  if (!isMailerConfigured()) {
    throw new Error('El envío por correo necesita configuración SMTP en backend/.env.')
  }

  // Google muestra las contraseñas de aplicación con espacios (xxxx xxxx xxxx xxxx)
  const cleanPass = MAIL_PASS!.replace(/\s+/g, '')
  const transporter = nodemailer.createTransport({
    host: MAIL_HOST!.trim(),
    port: Number(MAIL_PORT),
    secure: String(MAIL_SECURE).toLowerCase() === 'true' || Number(MAIL_PORT) === 465,
    auth: {
      user: MAIL_USER!.trim(),
      pass: cleanPass,
    },
  })

  await transporter.sendMail({
    from: `CIN SEVEN <${MAIL_USER!.trim()}>`,
    to: options.to,
    subject: options.subject,
    text: options.text,
    html: options.html,
  })
}
