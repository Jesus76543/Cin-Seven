import vine from '@vinejs/vine'

export const registerValidator = vine.compile(
  vine.object({
    email: vine.string().trim().email().maxLength(191),
    password: vine.string().minLength(8).maxLength(100),
    displayName: vine.string().trim().minLength(2).maxLength(40),
  })
)

export const loginValidator = vine.compile(
  vine.object({
    email: vine.string().trim().email().maxLength(191),
    password: vine.string().minLength(1).maxLength(100),
  })
)

export const googleAuthValidator = vine.compile(
  vine.object({
    idToken: vine.string().minLength(10),
  })
)

export const favoriteValidator = vine.compile(
  vine.object({
    movieId: vine.number().positive(),
    title: vine.string().trim().minLength(1).maxLength(200),
    posterPath: vine.string().maxLength(255).nullable().optional(),
  })
)

export const createTicketValidator = vine.compile(
  vine.object({
    code: vine.string().regex(/^CS[A-Z0-9]+$/),
    eventKey: vine.string().trim().minLength(1).maxLength(180),
    movieId: vine.number().min(0),
    title: vine.string().trim().minLength(1).maxLength(200),
    poster: vine.string().maxLength(300).nullable().optional(),
    date: vine.string().regex(/^\d{4}-\d{2}-\d{2}$/),
    time: vine.string().regex(/^\d{2}:\d{2}$/),
    venue: vine.string().trim().minLength(1).maxLength(120),
    venueShort: vine.string().trim().maxLength(60).optional(),
    venueAddress: vine.string().trim().maxLength(200).optional(),
    hall: vine.string().trim().minLength(1).maxLength(100),
    format: vine.string().trim().maxLength(120).optional(),
    seats: vine.array(vine.string().regex(/^[A-Z]\d{1,2}$/)).minLength(1).maxLength(6),
    price: vine.number().min(0).max(100000),
    total: vine.number().min(0).max(100000),
    payment: vine.object({
      method: vine.string().trim().minLength(1).maxLength(60).optional(),
      status: vine.string().trim().minLength(1).maxLength(40).optional(),
      reference: vine.string().regex(/^C7PAY[A-Z0-9]+$/),
    }),
  })
)

export const ticketEmailValidator = vine.compile(
  vine.object({ code: vine.string().regex(/^CS[A-Z0-9]+$/) })
)

export const createReviewValidator = vine.compile(
  vine.object({
    movieId: vine.number().positive(),
    rating: vine.number().min(1).max(5),
    comment: vine.string().trim().minLength(3).maxLength(500),
  })
)

export const createEventValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(3).maxLength(160),
    category: vine.string().trim().minLength(2).maxLength(60),
    description: vine.string().trim().minLength(5).maxLength(1000),
    eventDate: vine.string().regex(/^\d{4}-\d{2}-\d{2}$/),
    venueName: vine.string().trim().minLength(2).maxLength(120),
    price: vine.number().min(0).max(10000),
  })
)

export const inviteEmployeeValidator = vine.compile(
  vine.object({
    email: vine.string().trim().email().maxLength(191),
  })
)

export const scanTicketValidator = vine.compile(
  vine.object({
    code: vine.string().trim().minLength(3).maxLength(120),
  })
)

export const updateProfileValidator = vine.compile(
  vine.object({
    displayName: vine.string().trim().minLength(2).maxLength(40),
    preferences: vine.object({
      favoriteGenres: vine.array(vine.number().positive()).maxLength(20).optional(),
      notificationsEnabled: vine.boolean().optional(),
      theme: vine.enum(['dark', 'light'] as const).optional(),
    }).optional(),
  })
)

export const createScreeningValidator = vine.compile(
  vine.object({
    cinemaId: vine.number().positive(),
    hallId: vine.number().positive(),
    movieId: vine.number().positive(),
    movieTitle: vine.string().trim().minLength(1).maxLength(200),
    posterPath: vine.string().maxLength(255).nullable().optional(),
    screeningDate: vine.string().regex(/^\d{4}-\d{2}-\d{2}$/),
    screeningTime: vine.string().regex(/^\d{2}:\d{2}$/),
    price: vine.number().min(0).max(100000),
  })
)

export const createManagedMovieValidator = vine.compile(
  vine.object({
    tmdbId: vine.number().positive(),
    mediaType: vine.enum(['movie', 'tv'] as const),
    title: vine.string().trim().minLength(1).maxLength(200),
    posterPath: vine.string().maxLength(255).nullable().optional(),
    releaseDate: vine.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable().optional(),
  })
)

export const updateManagedMovieValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(1).maxLength(200),
    posterPath: vine.string().maxLength(255).nullable().optional(),
    releaseDate: vine.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable().optional(),
    active: vine.boolean(),
  })
)

export const updateHallValidator = vine.compile(
  vine.object({
    name: vine.string().trim().minLength(2).maxLength(100),
    format: vine.string().trim().minLength(2).maxLength(120),
    price: vine.number().min(0).max(100000),
    premiumSurcharge: vine.number().min(0).max(100000),
    times: vine.array(vine.string().regex(/^\d{2}:\d{2}$/)).minLength(1).maxLength(16),
  })
)

export const createHallValidator = vine.compile(
  vine.object({
    cinemaId: vine.number().positive(),
    slug: vine.string().trim().regex(/^[a-z0-9-]+$/).maxLength(60),
    name: vine.string().trim().minLength(2).maxLength(100),
    format: vine.string().trim().minLength(2).maxLength(120),
    price: vine.number().min(0).max(100000),
    premiumSurcharge: vine.number().min(0).max(100000),
    times: vine.array(vine.string().regex(/^\d{2}:\d{2}$/)).minLength(1).maxLength(16),
  })
)
