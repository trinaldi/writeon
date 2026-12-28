module Types
  class MutationType < Types::BaseObject
    field :add_affirmation, mutation: Mutations::AddAffirmation
    field :add_day, mutation: Mutations::AddDay
    field :add_journal, mutation: Mutations::AddJournal
    field :add_mood, mutation: Mutations::AddMood
    field :add_movie, mutation: Mutations::AddMovie
    field :add_note, mutation: Mutations::AddNote
    field :add_todo, mutation: Mutations::AddTodo
    field :add_user, mutation: Mutations::AddUser
    field :toggle_affirmation, mutation: Mutations::ToggleAffirmation
    field :login_user, mutation: Mutations::LoginUser
    field :update_movie_review, mutation: Mutations::UpdateMovieReview
    field :update_mood, mutation: Mutations::UpdateMood
    field :update_note, mutation: Mutations::UpdateNote
    field :update_todo, mutation: Mutations::UpdateTodo
    field :delete_todo, mutation: Mutations::DeleteTodo
    field :delete_note, mutation: Mutations::DeleteNote
    field :delete_mood, mutation: Mutations::DeleteMood
  end
end
