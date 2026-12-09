import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'

export default class Hall extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare cinemaId: number

  @column()
  declare slug: string

  @column()
  declare name: string

  @column()
  declare format: string

  @column()
  declare price: number

  @column()
  declare premiumSurcharge: number

  @column({
    prepare: (value: string[]) => JSON.stringify(value),
    consume: (value: string | string[]) => (typeof value === 'string' ? JSON.parse(value) : value),
  })
  declare times: string[]

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @belongsTo(() => Cinema)
  declare cinema: BelongsTo<typeof Cinema>
}
