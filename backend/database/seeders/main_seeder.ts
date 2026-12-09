import { BaseSeeder } from '@adonisjs/lucid/seeders'
import bcrypt from 'bcryptjs'
import User from '#models/user'
import Profile from '#models/profile'
import Cinema from '#models/cinema'
import Hall from '#models/hall'
import CinematicEvent from '#models/cinematic_event'
import Notification from '#models/notification'

export default class MainSeeder extends BaseSeeder {
  async run() {
    const adminEmail = 'admin@cinseven.app'
    let admin = await User.findBy('email', adminEmail)
    if (!admin) {
      const passwordHash = await bcrypt.hash('Admin1234!', 10)
      admin = await User.create({ email: adminEmail, passwordHash, role: 'admin' })
      await Profile.create({ userId: admin.id, displayName: 'Admin CIN SEVEN' })
    }

    const existingCinemas = await Cinema.all()
    if (existingCinemas.length === 0) {
      const reforma = await Cinema.create({
        slug: 'reforma',
        name: 'CIN SEVEN · Reforma',
        shortName: 'Reforma',
        district: 'Cuauhtémoc',
        address: 'Av. Paseo de la Reforma 222, CDMX',
        active: true,
      })
      const polanco = await Cinema.create({
        slug: 'polanco',
        name: 'CIN SEVEN · Polanco',
        shortName: 'Polanco',
        district: 'Miguel Hidalgo',
        address: 'Av. Ejército Nacional 843, CDMX',
        active: true,
      })
      const coyoacan = await Cinema.create({
        slug: 'coyoacan',
        name: 'CIN SEVEN · Coyoacán',
        shortName: 'Coyoacán',
        district: 'Coyoacán',
        address: 'Av. Miguel Ángel de Quevedo 247, CDMX',
        active: true,
      })

      await Hall.createMany([
        { cinemaId: reforma.id, slug: 'sala-1', name: 'Sala 1 · Tradicional', format: '2D · Subtitulada', price: 95, premiumSurcharge: 30, times: ['13:30', '16:15', '19:00', '21:45'] },
        { cinemaId: reforma.id, slug: 'sala-imax', name: 'Sala IMAX Láser', format: 'IMAX · Dolby Atmos', price: 145, premiumSurcharge: 40, times: ['14:00', '17:30', '20:45'] },
        { cinemaId: polanco.id, slug: 'sala-vip', name: 'Sala Platino 3D', format: 'VIP · Reclinable', price: 185, premiumSurcharge: 45, times: ['15:00', '18:15', '21:30'] },
        { cinemaId: polanco.id, slug: 'sala-2', name: 'Sala 2 · Digital', format: '2D · Español', price: 95, premiumSurcharge: 30, times: ['13:00', '16:00', '19:15'] },
        { cinemaId: coyoacan.id, slug: 'sala-arte', name: 'Sala Cine de Arte', format: '4K · Subtitulada', price: 85, premiumSurcharge: 25, times: ['14:30', '17:15', '20:00'] },
      ])
    }

    const existingEvents = await CinematicEvent.all()
    if (existingEvents.length === 0) {
      await CinematicEvent.createMany([
        {
          title: 'Maratón Nocturno Ciencia Ficción',
          category: 'Maratón',
          description: 'Tres clásicos modernos en proyección 4K con sonido Dolby Atmos y combo de medianoche.',
          eventDate: '2026-12-18',
          venueName: 'CIN SEVEN · Reforma',
          price: 260,
          active: true,
        },
        {
          title: 'Ciclo Cine de Autor Japonés',
          category: 'Ciclo Especial',
          description: 'Funciones comentadas de animación y drama contemporáneo en versión original subtitulada.',
          eventDate: '2026-12-20',
          venueName: 'CIN SEVEN · Coyoacán',
          price: 140,
          active: true,
        },
        {
          title: 'Premiere Exclusiva Club CIN SEVEN',
          category: 'Premiere',
          description: 'Acceso anticipado con alfombra roja, póster conmemorativo y bebida de cortesía.',
          eventDate: '2026-12-22',
          venueName: 'CIN SEVEN · Polanco',
          price: 220,
          active: true,
        },
      ])
    }

    const existingNotifs = await Notification.all()
    if (existingNotifs.length === 0) {
      await Notification.createMany([
        {
          userId: null,
          title: 'Bienvenido a CIN SEVEN',
          message: 'Explora la cartelera, reserva tus asientos en nuestra sala 3D y revisa los próximos eventos especiales.',
          kind: 'promo',
          isRead: false,
        },
        {
          userId: null,
          title: 'Preventas abiertas',
          message: 'Ya puedes apartar tus lugares en primera fila o zona preferente para los estrenos de la semana.',
          kind: 'premiere',
          isRead: false,
        },
      ])
    }
  }
}
