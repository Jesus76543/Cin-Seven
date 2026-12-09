import { BaseSchema } from '@adonisjs/lucid/schema'

export default class extends BaseSchema {
  async up() {
    this.schema.createTable('users', (table) => {
      table.increments('id')
      table.string('email', 191).notNullable().unique()
      table.string('password_hash', 255).notNullable()
      table.enum('role', ['user', 'admin']).notNullable().defaultTo('user')
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
    })

    this.schema.createTable('profiles', (table) => {
      table.increments('id')
      table.integer('user_id').unsigned().notNullable().references('id').inTable('users').onDelete('CASCADE')
      table.string('display_name', 60).notNullable()
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
    })

    this.schema.createTable('favorites', (table) => {
      table.integer('user_id').unsigned().notNullable().references('id').inTable('users').onDelete('CASCADE')
      table.integer('movie_id').notNullable()
      table.string('movie_title', 200).notNullable()
      table.string('poster_path', 255).nullable()
      table.timestamp('created_at', { useTz: true }).notNullable().defaultTo(this.now())
      table.primary(['user_id', 'movie_id'])
    })
  }

  async down() {
    this.schema.dropTableIfExists('favorites')
    this.schema.dropTableIfExists('profiles')
    this.schema.dropTableIfExists('users')
  }
}
