import { DateTime } from 'luxon'
import { BaseModel, column } from '@adonisjs/lucid/orm'

export default class ManagedMovie extends BaseModel {
  static table = 'managed_movies'

  @column({ isPrimary: true }) declare id: number
  @column() declare tmdbId: number
  @column() declare mediaType: 'movie' | 'tv'
  @column() declare title: string
  @column() declare posterPath: string | null
  @column() declare releaseDate: string | null
  @column() declare active: boolean
  @column.dateTime({ autoCreate: true }) declare createdAt: DateTime
}
