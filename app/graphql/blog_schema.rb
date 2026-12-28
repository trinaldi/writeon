# rubocop: disable-next GraphQL/MaxComplexitySchema
class BlogSchema < GraphQL::Schema
  mutation(Types::MutationType)
  query(Types::QueryType)

  use GraphQL::Dataloader

  max_depth Rails.env.development? ? nil : 10
  validate_max_errors(100)

  default_page_size 20
  default_max_page_size 50
end
