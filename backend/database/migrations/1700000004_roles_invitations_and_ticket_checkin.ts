import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.raw(
      "ALTER TABLE users MODIFY COLUMN role ENUM('user','employee','admin') NOT NULL DEFAULT 'user'"
    )

    this.schema.createTable('employee_invitations', (table) => {
      table.increments('id')
      table.string('email', 191).notNullable().unique()
      table
        .integer('invited_by')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('users')
        .onDelete('SET NULL')
      table.enum('status', ['pending', 'accepted', 'revoked']).notNullable().defaultTo('pending')
      table
        .integer('accepted_user_id')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('users')
        .onDelete('SET NULL')
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.timestamp('accepted_at', { useTz: true }).nullable()
    })

    this.schema.alterTable('tickets', (table) => {
      table.enum('status', ['active', 'used']).notNullable().defaultTo('active')
      table.timestamp('checked_in_at', { useTz: true }).nullable()
      table
        .integer('checked_in_by')
        .unsigned()
        .nullable()
        .references('id')
        .inTable('users')
        .onDelete('SET NULL')
      table.index(['status'])
    })
  }

  async down() {
    this.schema.alterTable('tickets', (table) => {
      table.dropForeign(['checked_in_by'])
      table.dropIndex(['status'])
      table.dropColumn('checked_in_by')
      table.dropColumn('checked_in_at')
      table.dropColumn('status')
    })

    this.schema.dropTableIfExists('employee_invitations')

    this.schema.raw(
      "UPDATE users SET role = 'user' WHERE role = 'employee'"
    )
    this.schema.raw(
      "ALTER TABLE users MODIFY COLUMN role ENUM('user','admin') NOT NULL DEFAULT 'user'"
    )
  }
}
