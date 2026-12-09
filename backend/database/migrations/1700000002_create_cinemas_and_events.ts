import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('cinemas', (table) => {
      table.increments('id')
      table.string('slug', 60).notNullable().unique()
      table.string('name', 120).notNullable()
      table.string('short_name', 60).notNullable()
      table.string('district', 80).notNullable()
      table.string('address', 200).notNullable()
      table.boolean('active').notNullable().defaultTo(true)
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
    })

    this.schema.createTable('halls', (table) => {
      table.increments('id')
      table.integer('cinema_id').unsigned().notNullable().references('id').inTable('cinemas').onDelete('CASCADE')
      table.string('slug', 60).notNullable()
      table.string('name', 100).notNullable()
      table.string('format', 120).notNullable()
      table.integer('price').notNullable().defaultTo(95)
      table.integer('premium_surcharge').notNullable().defaultTo(30)
      table.json('times').notNullable()
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
    })

    this.schema.createTable('cinematic_events', (table) => {
      table.increments('id')
      table.string('title', 160).notNullable()
      table.string('category', 60).notNullable()
      table.text('description').notNullable()
      table.string('event_date', 30).notNullable()
      table.string('venue_name', 120).notNullable()
      table.integer('price').notNullable().defaultTo(150)
      table.string('poster_url', 300).nullable()
      table.boolean('active').notNullable().defaultTo(true)
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
    })

    this.schema.createTable('reviews', (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('id').inTable('users').onDelete('CASCADE')
      table.integer('movie_id').notNullable()
      table.string('author_name', 60).notNullable()
      table.integer('rating').notNullable()
      table.text('comment').notNullable()
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.index(['movie_id'])
    })

    this.schema.createTable('notifications', (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().nullable().references('id').inTable('users').onDelete('CASCADE')
      table.string('title', 140).notNullable()
      table.text('message').notNullable()
      table.string('kind', 40).notNullable().defaultTo('info')
      table.boolean('is_read').notNullable().defaultTo(false)
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
    })
  }

  async down() {
    this.schema.dropTableIfExists('notifications')
    this.schema.dropTableIfExists('reviews')
    this.schema.dropTableIfExists('cinematic_events')
    this.schema.dropTableIfExists('halls')
    this.schema.dropTableIfExists('cinemas')
  }
}
