import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('managed_movies', (table) => {
      table.increments('id')
      table.integer('tmdb_id').unsigned().notNullable()
      table.string('media_type', 8).notNullable()
      table.string('title', 200).notNullable()
      table.string('poster_path', 255).nullable()
      table.string('release_date', 10).nullable()
      table.boolean('active').notNullable().defaultTo(true)
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.unique(['tmdb_id', 'media_type'])
      table.index(['active', 'release_date'])
    })
  }

  async down() {
    this.schema.dropTableIfExists('managed_movies')
  }
}
