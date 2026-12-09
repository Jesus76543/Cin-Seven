import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('tickets', (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('id').inTable('users').onDelete('CASCADE')
      table.string('code', 40).notNullable().unique()
      table.string('event_key', 180).notNullable()
      table.integer('movie_id').notNullable()
      table.string('title', 200).notNullable()
      table.string('poster', 300).nullable()
      table.string('screening_date', 20).notNullable()
      table.string('screening_time', 10).notNullable()
      table.string('venue', 120).notNullable()
      table.string('venue_short', 60).notNullable()
      table.string('venue_address', 200).notNullable().defaultTo('')
      table.string('hall', 100).notNullable()
      table.string('format', 120).notNullable().defaultTo('')
      table.json('seats').notNullable()
      table.integer('price').notNullable()
      table.integer('total').notNullable()
      table.string('customer_email', 191).notNullable()
      table.string('payment_method', 60).notNullable().defaultTo('Tarjeta de prueba')
      table.string('payment_status', 40).notNullable().defaultTo('APROBADO')
      table.string('payment_reference', 60).notNullable()
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.index(['user_id'])
      table.index(['event_key'])
    })

    this.schema.createTable('ticket_seats', (table) => {
      table.string('event_key', 180).notNullable()
      table.string('seat_id', 10).notNullable()
      table.integer('ticket_id').unsigned().notNullable().references('id').inTable('tickets').onDelete('CASCADE')
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.primary(['event_key', 'seat_id'])
    })
  }

  async down() {
    this.schema.dropTableIfExists('ticket_seats')
    this.schema.dropTableIfExists('tickets')
  }
}
