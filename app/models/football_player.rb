class FootballPlayer < ApplicationRecord
  POSITIONS = %w[GK DEF MID ATT].freeze
  WORLD_CUP_YEARS = [
    1930, 1934, 1938,
    1950, 1954, 1958,
    1962, 1966, 1970,
    1974, 1978, 1982,
    1986, 1990, 1994,
    1998, 2002, 2006,
    2010, 2014, 2018,
    2022
  ].freeze
  OVERALL_RANGE = (60..99).freeze

  validates :name, presence: true
  validates :normalized_name, presence: true, uniqueness: { scope: :world_cup_year }
  validates :country, presence: true
  validates :world_cup_year, presence: true, inclusion: { in: WORLD_CUP_YEARS }
  validates :position, presence: true, inclusion: { in: POSITIONS }
  validates :overall, presence: true, numericality: { only_integer: true, in: OVERALL_RANGE }

  before_validation :set_normalized_name

  scope :by_position, ->(position) { where(position: position) }
  scope :by_country, ->(country) { where(country: country) }
  scope :by_world_cup_year, ->(year) { where(world_cup_year: year) }
  scope :ordered_by_overall, -> { order(overall: :desc, name: :asc) }
  scope :goalkeepers, -> { where(position: "GK") }
  scope :defenders, -> { where(position: "DEF") }
  scope :midfielders, -> { where(position: "MID") }
  scope :attackers, -> { where(position: "ATT") }

  private

  def set_normalized_name
    return if normalized_name.present?

    self.normalized_name = name.to_s.parameterize(separator: "_")
  end
end
