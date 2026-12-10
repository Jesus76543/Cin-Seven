import { DateTime } from 'luxon'
import { BaseModel, column } from '@adonisjs/lucid/orm'

export default class Ticket extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare userId: number

  @column()
  declare code: string

  @column()
  declare eventKey: string

  @column()
  declare movieId: number

  @column()
  declare title: string

  @column()
  declare poster: string | null

  @column()
  declare screeningDate: string

  @column()
  declare screeningTime: string

  @column()
  declare venue: string

  @column()
  declare venueShort: string

  @column()
  declare venueAddress: string

  @column()
  declare hall: string

  @column()
  declare format: string

  @column({
    prepare: (value: string[]) => JSON.stringify(value),
    consume: (value: string | string[]) => (typeof value === 'string' ? JSON.parse(value) : value),
  })
  declare seats: string[]

  @column()
  declare price: number

  @column()
  declare total: number

  @column()
  declare customerEmail: string

  @column()
  declare paymentMethod: string

  @column()
  declare paymentStatus: string

  @column()
  declare paymentReference: string

  @column()
  declare status: 'active' | 'used'

  @column.dateTime()
  declare checkedInAt: DateTime | null

  @column()
  declare checkedInBy: number | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime
}
