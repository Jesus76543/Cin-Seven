import { DateTime } from 'luxon'
import bcrypt from 'bcryptjs'
import crypto from 'node:crypto'
import { OAuth2Client } from 'google-auth-library'
import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import User from '#models/user'
import Profile from '#models/profile'
import EmployeeInvitation from '#models/employee_invitation'
import { isMailerConfigured, sendCinSevenEmail } from '#services/mailer'
import { welcomeUserEmail } from '#services/email_templates'
import {
  favoriteValidator,
  googleAuthValidator,
  loginValidator,
  registerValidator,
  updateProfileValidator,
} from '#validators/cinseven_validators'

async function createAuthToken(user: User) {
  const token = await User.accessTokens.create(user, ['*'])
  return token.value!.release()
}

export default class AuthController {
  async config({ response }: HttpContext) {
    return response.ok({
      googleClientId: process.env.GOOGLE_CLIENT_ID?.trim() || '',
      googleMobileClientId: process.env.GOOGLE_MOBILE_CLIENT_ID?.trim() || '',
    })
  }

  async invitationStatus({ request, response }: HttpContext) {
    const email = String(request.qs().email || '').trim().toLowerCase()
    if (!email) {
      return response.ok({ email: '', invitedAsEmployee: false })
    }
    const invitation = await EmployeeInvitation.query()
      .where('email', email)
      .where('status', 'pending')
      .first()

    return response.ok({
      email,
      invitedAsEmployee: Boolean(invitation),
    })
  }

  async register({ request, response }: HttpContext) {
    const payload = await request.validateUsing(registerValidator)
    const email = payload.email.toLowerCase()

    const existing = await User.findBy('email', email)
    if (existing) {
      return response.conflict({ message: 'Ese correo ya tiene una cuenta.' })
    }

    const pendingInvitation = await EmployeeInvitation.query()
      .where('email', email)
      .where('status', 'pending')
      .first()

    const assignedRole: 'user' | 'employee' = pendingInvitation ? 'employee' : 'user'
    const passwordHash = await bcrypt.hash(payload.password, 10)
    const user = await User.create({ email, passwordHash, role: assignedRole })
    const profile = await Profile.create({ userId: user.id, displayName: payload.displayName })

    if (pendingInvitation) {
      pendingInvitation.status = 'accepted'
      pendingInvitation.acceptedUserId = user.id
      pendingInvitation.acceptedAt = DateTime.now()
      await pendingInvitation.save()
    }

    if (isMailerConfigured()) {
      const rendered = welcomeUserEmail({
        displayName: profile.displayName,
        email: user.email,
      })
      sendCinSevenEmail({ to: user.email, ...rendered }).catch(() => {})
    }

    return response.created({
      token: await createAuthToken(user),
      user: {
        id: user.id,
        email: user.email,
        displayName: profile.displayName,
        preferences: profile.preferences,
        role: user.role,
      },
    })
  }

  async login({ request, response }: HttpContext) {
    const payload = await request.validateUsing(loginValidator)
    const email = payload.email.toLowerCase()

    const user = await User.findBy('email', email)
    if (!user || !(await bcrypt.compare(payload.password, user.passwordHash))) {
      return response.unauthorized({ message: 'Correo o contraseña incorrectos.' })
    }

    const profile = await Profile.findBy('user_id', user.id)
    return response.ok({
      token: await createAuthToken(user),
      user: {
        id: user.id,
        email: user.email,
        displayName: profile?.displayName ?? user.email.split('@')[0],
        preferences: profile?.preferences ?? null,
        role: user.role,
      },
    })
  }

  async google({ request, response }: HttpContext) {
    const webClientId = process.env.GOOGLE_CLIENT_ID?.trim() || ''
    const mobileClientId = process.env.GOOGLE_MOBILE_CLIENT_ID?.trim() || ''
    const audiences = [webClientId, mobileClientId].filter(Boolean)
    if (audiences.length === 0) {
      return response.serviceUnavailable({
        message: 'Acceso con Google disponible al completar su configuración (GOOGLE_CLIENT_ID).',
      })
    }

    const { idToken } = await request.validateUsing(googleAuthValidator)
    const oauthClient = new OAuth2Client(audiences[0])
    const info = await oauthClient
      .verifyIdToken({ idToken, audience: audiences })
      .then((ticket) => ticket.getPayload())
      .catch(() => null)
    if (!info?.email || info.email_verified !== true) {
      return response.unauthorized({ message: 'Token de Google inválido.' })
    }

    const email = info.email.toLowerCase()
    let user = await User.findBy('email', email)
    if (!user) {
      const pendingInvitation = await EmployeeInvitation.query()
        .where('email', email)
        .where('status', 'pending')
        .first()
      const assignedRole: 'user' | 'employee' = pendingInvitation ? 'employee' : 'user'
      const randomHash = await bcrypt.hash(crypto.randomUUID(), 10)
      user = await User.create({ email, passwordHash: randomHash, role: assignedRole })
      await Profile.create({
        userId: user.id,
        displayName: (info.name || email.split('@')[0]).slice(0, 40),
      })
      if (pendingInvitation) {
        pendingInvitation.status = 'accepted'
        pendingInvitation.acceptedUserId = user.id
        pendingInvitation.acceptedAt = DateTime.now()
        await pendingInvitation.save()
      }
      if (isMailerConfigured()) {
        const rendered = welcomeUserEmail({
          displayName: (info.name || email.split('@')[0]).slice(0, 40),
          email: user.email,
        })
        sendCinSevenEmail({ to: user.email, ...rendered }).catch(() => {})
      }
    }

    const profile = await Profile.findBy('user_id', user.id)
    return response.ok({
      token: await createAuthToken(user),
      user: {
        id: user.id,
        email: user.email,
        displayName: profile?.displayName ?? email.split('@')[0],
        preferences: profile?.preferences ?? null,
        role: user.role,
      },
    })
  }

  async me({ authUser, response }: HttpContext) {
    const user = await User.find(authUser!.id)
    if (!user) return response.unauthorized({ message: 'Sesión inválida.' })
    const profile = await Profile.findBy('user_id', user.id)
    return response.ok({
      user: {
        id: user.id,
        email: user.email,
        displayName: profile?.displayName ?? user.email.split('@')[0],
        preferences: profile?.preferences ?? null,
        role: user.role,
      },
    })
  }

  async updateProfile({ authUser, request, response }: HttpContext) {
    const payload = await request.validateUsing(updateProfileValidator)
    const profile = await Profile.findBy('user_id', authUser!.id)
    if (!profile) return response.notFound({ message: 'No se encontró tu perfil.' })
    profile.displayName = payload.displayName
    if (payload.preferences) {
      profile.preferences = { ...(profile.preferences ?? {}), ...payload.preferences }
    }
    await profile.save()
    return response.ok({ profile: { displayName: profile.displayName, preferences: profile.preferences } })
  }

  async logout({ auth, response }: HttpContext) {
    await auth.use('api').invalidateToken()
    return response.noContent()
  }

  async favorites({ authUser, response }: HttpContext) {
    const rows = await db
      .from('favorites')
      .where('user_id', authUser!.id)
      .orderBy('created_at', 'desc')

    return response.ok({
      favorites: rows.map((row) => ({
        id: row.movie_id,
        title: row.movie_title,
        poster_path: row.poster_path,
      })),
    })
  }

  async addFavorite({ authUser, request, response }: HttpContext) {
    const { movieId, title, posterPath } = await request.validateUsing(favoriteValidator)
    const exists = await db
      .from('favorites')
      .where({ user_id: authUser!.id, movie_id: movieId })
      .first()

    if (!exists) {
      await db.table('favorites').insert({
        user_id: authUser!.id,
        movie_id: movieId,
        movie_title: title,
        poster_path: posterPath ?? null,
      })
    }
    return response.created({ added: true })
  }

  async removeFavorite({ authUser, params, response }: HttpContext) {
    const movieId = Number(params.movieId)
    await db
      .from('favorites')
      .where({ user_id: authUser!.id, movie_id: movieId })
      .delete()
    return response.noContent()
  }
}
