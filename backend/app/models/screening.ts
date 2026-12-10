import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Cinema from '#models/cinema'
import Hall from '#models/hall'

export default class Screening extends BaseModel {
  @column({ isPrimary: true }) declare id: number
  @column() declare cinemaId: number
  @column() declare hallId: number
  @column() declare movieId: number
  @column() declare movieTitle: string
  @column() declare posterPath: string | null
  @column() declare screeningDate: string
  @column() declare screeningTime: string
  @column() declare price: number
  @column() declare active: boolean
  @column.dateTime({ autoCreate: true }) declare createdAt: DateTime

  @belongsTo(() => Cinema) declare cinema: BelongsTo<typeof Cinema>
  @belongsTo(() => Hall) declare hall: BelongsTo<typeof Hall>
}
