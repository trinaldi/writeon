module Mutations
  class UpdateMovie < Mutations::BaseMutation
    argument :day_id, ID, required: true
    argument :movie_id, ID, required: true
    argument :plot, String, required: false
    argument :rating, Integer, required: false
    argument :review, String, required: false
    argument :title, String, required: false
    argument :watched_at, GraphQL::Types::ISO8601DateTime, required: false
    argument :year, Integer, required: false

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, movie_id:, **attributes)
      authenticate_user!
      return failure('No attributes provided') if attributes.values.all?(&:nil?)

      day = current_user.days.find(day_id)
      movie = day.movies.find(movie_id)

      update_movie(day, movie, attributes)
    rescue Mongoid::Errors::DocumentNotFound
      failure('Record not found')
    end

    private

    def update_movie(day, movie, attributes)
      attributes.compact!
      success = movie.update(attributes)

      {
        day: success ? day : nil,
        errors: success ? [] : movie.errors.full_messages
      }
    end

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
