import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.alterTable('halls', (table) => {
      table.unique(['cinema_id', 'slug'])
    })

    this.schema.alterTable('profiles', (table) => {
      table.json('preferences').nullable()
    })

    this.schema.createTable('notification_reads', (table) => {
      table.integer('user_id').unsigned().notNullable().references('id').inTable('users').onDelete('CASCADE')
      table.integer('notification_id').unsigned().notNullable().references('id').inTable('notifications').onDelete('CASCADE')
      table.timestamp('read_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.primary(['user_id', 'notification_id'])
    })

    this.schema.createTable('auth_access_tokens', (table) => {
      table.increments('id')
      table.integer('tokenable_id').unsigned().notNullable().references('id').inTable('users').onDelete('CASCADE')
      table.string('type').notNullable()
      table.string('name').nullable()
      table.string('hash').notNullable()
      table.text('abilities').notNullable()
      table.timestamp('created_at').nullable()
      table.timestamp('updated_at').nullable()
      table.timestamp('last_used_at').nullable()
      table.timestamp('expires_at').nullable()
      table.index(['tokenable_id', 'type'])
    })

    this.schema.createTable('screenings', (table) => {
      table.increments('id')
      table.integer('cinema_id').unsigned().notNullable().references('id').inTable('cinemas').onDelete('CASCADE')
      table.integer('hall_id').unsigned().notNullable().references('id').inTable('halls').onDelete('CASCADE')
      table.integer('movie_id').unsigned().notNullable()
      table.string('movie_title', 200).notNullable()
      table.string('poster_path', 255).nullable()
      table.string('screening_date', 10).notNullable()
      table.string('screening_time', 5).notNullable()
      table.integer('price').unsigned().notNullable()
      table.boolean('active').notNullable().defaultTo(true)
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.index(['movie_id', 'screening_date', 'active'], 'screenings_movie_date_active_idx')
      table.index(['cinema_id', 'screening_date'], 'screenings_cinema_date_idx')
      table.unique(['hall_id', 'screening_date', 'screening_time'], { indexName: 'screenings_hall_time_unique' })
    })
  }

  async down() {
    this.schema.dropTableIfExists('screenings')
    this.schema.dropTableIfExists('notification_reads')
    this.schema.dropTableIfExists('auth_access_tokens')
    this.schema.alterTable('profiles', (table) => table.dropColumn('preferences'))
    this.schema.alterTable('halls', (table) => table.dropUnique(['cinema_id', 'slug']))
  }
}
