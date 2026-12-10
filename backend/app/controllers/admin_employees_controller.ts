import { DateTime } from 'luxon'
import type { HttpContext } from '@adonisjs/core/http'
import User from '#models/user'
import EmployeeInvitation from '#models/employee_invitation'
import { inviteEmployeeValidator } from '#validators/cinseven_validators'
import { isMailerConfigured, sendCinSevenEmail } from '#services/mailer'
import { employeeInvitationEmail } from '#services/email_templates'

export default class AdminEmployeesController {
  async index({ response }: HttpContext) {
    const [activeEmployees, pendingInvitations] = await Promise.all([
      User.query().where('role', 'employee').preload('profile').orderBy('created_at', 'desc'),
      EmployeeInvitation.query().where('status', 'pending').orderBy('created_at', 'desc'),
    ])

    return response.ok({
      employees: activeEmployees.map((emp) => ({
        id: emp.id,
        email: emp.email,
        displayName: emp.profile?.displayName ?? emp.email.split('@')[0],
        role: emp.role,
        createdAt: emp.createdAt?.toISO() ?? new Date().toISOString(),
      })),
      pendingInvitations: pendingInvitations.map((inv) => ({
        id: inv.id,
        email: inv.email,
        status: inv.status,
        createdAt: inv.createdAt?.toISO() ?? new Date().toISOString(),
      })),
    })
  }

  async store({ authUser, request, response }: HttpContext) {
    const payload = await request.validateUsing(inviteEmployeeValidator)
    const email = payload.email.toLowerCase()

    const existingUser = await User.findBy('email', email)
    if (existingUser) {
      if (existingUser.role === 'admin') {
        return response.conflict({ message: 'Ese correo pertenece a un administrador.' })
      }
      if (existingUser.role === 'employee') {
        return response.conflict({ message: 'Ese correo ya está registrado como empleado.' })
      }

      existingUser.role = 'employee'
      await existingUser.save()

      let inv = await EmployeeInvitation.findBy('email', email)
      if (!inv) {
        inv = new EmployeeInvitation()
        inv.email = email
      }
      inv.invitedBy = authUser!.id
      inv.status = 'accepted'
      inv.acceptedUserId = existingUser.id
      inv.acceptedAt = DateTime.now()
      await inv.save()

      if (isMailerConfigured()) {
        const rendered = employeeInvitationEmail({ email, promoted: true })
        sendCinSevenEmail({ to: email, ...rendered }).catch(() => {})
      }

      return response.ok({
        promoted: true,
        message: 'Usuario existente promovido a empleado.',
        email,
      })
    }

    let invitation = await EmployeeInvitation.findBy('email', email)
    if (invitation) {
      if (invitation.status === 'pending') {
        return response.conflict({
          message: 'Ya existe una invitación pendiente para ese correo.',
        })
      }
      invitation.invitedBy = authUser!.id
      invitation.status = 'pending'
      invitation.acceptedUserId = null
      invitation.acceptedAt = null
      await invitation.save()
    } else {
      invitation = await EmployeeInvitation.create({
        email,
        invitedBy: authUser!.id,
        status: 'pending',
        acceptedUserId: null,
        acceptedAt: null,
      })
    }

    let emailSent = false
    if (isMailerConfigured()) {
      try {
        const rendered = employeeInvitationEmail({ email, promoted: false })
        await sendCinSevenEmail({ to: email, ...rendered })
        emailSent = true
      } catch {
        emailSent = false
      }
    }

    return response.created({
      promoted: false,
      emailSent,
      message: emailSent
        ? 'Correo autorizado y notificación enviada por email. El empleado ya puede completar su registro.'
        : 'Correo autorizado. El empleado ya puede completar su registro en la app.',
      invitation: {
        id: invitation.id,
        email: invitation.email,
        status: invitation.status,
        createdAt: invitation.createdAt?.toISO() ?? new Date().toISOString(),
      },
    })
  }

  async destroy({ params, request, response }: HttpContext) {
    const id = Number(params.id)
    const type = String(request.qs().type || 'employee')

    if (type === 'invitation') {
      const inv = await EmployeeInvitation.find(id)
      if (!inv) {
        return response.notFound({ message: 'Invitación no encontrada.' })
      }
      inv.status = 'revoked'
      await inv.save()
      return response.ok({ removed: true })
    }

    const user = await User.query().where('id', id).where('role', 'employee').first()
    if (!user) {
      return response.notFound({ message: 'Empleado no encontrado.' })
    }

    user.role = 'user'
    await user.save()

    await EmployeeInvitation.query()
      .where('email', user.email)
      .update({ status: 'revoked' })

    return response.ok({ removed: true })
  }
}
