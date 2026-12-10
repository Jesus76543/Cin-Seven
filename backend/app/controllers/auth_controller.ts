import { DateTime } from 'luxon'
import bcrypt from 'bcryptjs'
import jwt from 'jsonwebtoken'
import { OAuth2Client } from 'google-auth-library'
import type { HttpContext } from '@adonisjs/core/http'
import db from '@adonisjs/lucid/services/db'
import env from '#start/env'
import User from '#models/user'
import Profile from '#models/profile'
import EmployeeInvitation from '#models/employee_invitation'
import {
  favoriteValidator,
  googleAuthValidator,
  loginValidator,
  registerValidator,
} from '#validators/cinseven_validators'

function signUserToken(user: User) {
  return jwt.sign(
    { sub: user.id, email: user.email, role: user.role },
    env.get('JWT_SECRET'),
    { expiresIn: '7d' }
  )
}

export default class AuthController {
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

    return response.created({
      token: signUserToken(user),
      user: {
        id: user.id,
        email: user.email,
        displayName: profile.displayName,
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
      token: signUserToken(user),
      user: {
        id: user.id,
        email: user.email,
        displayName: profile?.displayName ?? user.email.split('@')[0],
        role: user.role,
      },
    })
  }

  async google({ request, response }: HttpContext) {
    const clientId = process.env.GOOGLE_CLIENT_ID?.trim()
    if (!clientId) {
      return response.serviceUnavailable({
        message: 'Acceso con Google disponible al completar su configuración (GOOGLE_CLIENT_ID).',
      })
    }

    const { idToken } = await request.validateUsing(googleAuthValidator)
    const oauthClient = new OAuth2Client(clientId)
    const ticket = await oauthClient.verifyIdToken({ idToken, audience: clientId })
    const info = ticket.getPayload()
    if (!info?.email) {
      return response.unauthorized({ message: 'Token de Google inválido.' })
    }

    const email = info.email.toLowerCase()
    let user = await User.findBy('email', email)
    if (!user) {
      const randomHash = await bcrypt.hash(crypto.randomUUID(), 10)
      user = await User.create({ email, passwordHash: randomHash, role: 'user' })
      await Profile.create({
        userId: user.id,
        displayName: (info.name || email.split('@')[0]).slice(0, 40),
      })
    }

    const profile = await Profile.findBy('user_id', user.id)
    return response.ok({
      token: signUserToken(user),
      user: {
        id: user.id,
        email: user.email,
        displayName: profile?.displayName ?? email.split('@')[0],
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
        role: user.role,
      },
    })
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
