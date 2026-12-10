import { DateTime } from 'luxon'
import { BaseModel, column } from '@adonisjs/lucid/orm'

export default class EmployeeInvitation extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare email: string

  @column()
  declare invitedBy: number | null

  @column()
  declare status: 'pending' | 'accepted' | 'revoked'

  @column()
  declare acceptedUserId: number | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime()
  declare acceptedAt: DateTime | null
}
