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
