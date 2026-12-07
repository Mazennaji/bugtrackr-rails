class CommentReaction < ApplicationRecord
  ALLOWED_EMOJIS = %w[thumbs_up rocket eyes heart tada thumbs_down].freeze

  belongs_to :comment
  belongs_to :user

  validates :emoji, presence: true, inclusion: { in: ALLOWED_EMOJIS }
  validates :emoji, uniqueness: { scope: [ :comment_id, :user_id ], message: "already reacted with this emoji" }
end
