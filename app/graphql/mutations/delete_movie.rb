module Mutations
  class DeleteMovie < Mutations::BaseMutation
    argument :day_id, ID, required: true
    argument :movie_id, ID, required: true

    field :errors, [String], null: false
    field :day, Types::DayType, null: true

    def resolve(day_id:, movie_id:)
      authenticate_user!

      day = current_user.days.find(day_id)
      movie = day.movies.find(movie_id)

      movie.destroy

      { day: day, errors: [] }
    rescue Mongoid::Errors::DocumentNotFound
      failure('Record not found')
    end

    private

    def failure(message)
      { day: nil, errors: [message] }
    end
  end
end
