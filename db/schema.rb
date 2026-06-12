# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_06_11_190000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "drafted_players", force: :cascade do |t|
    t.boolean "auto_picked", default: false, null: false
    t.datetime "created_at", null: false
    t.integer "draft_round", null: false
    t.bigint "football_player_id", null: false
    t.string "formation_slot"
    t.integer "pick_number", null: false
    t.integer "pick_position", null: false
    t.bigint "room_id", null: false
    t.bigint "room_player_id", null: false
    t.integer "turn_number", null: false
    t.datetime "updated_at", null: false
    t.index ["football_player_id"], name: "index_drafted_players_on_football_player_id"
    t.index ["room_id", "football_player_id"], name: "index_drafted_players_on_room_id_and_football_player_id", unique: true
    t.index ["room_id", "pick_number"], name: "index_drafted_players_on_room_id_and_pick_number", unique: true
    t.index ["room_id", "turn_number", "room_player_id", "pick_position"], name: "index_drafted_players_on_room_turn_player_position", unique: true
    t.index ["room_id"], name: "index_drafted_players_on_room_id"
    t.index ["room_player_id", "formation_slot"], name: "index_drafted_players_on_room_player_and_formation_slot", unique: true
    t.index ["room_player_id"], name: "index_drafted_players_on_room_player_id"
  end

  create_table "football_players", force: :cascade do |t|
    t.string "country", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "normalized_name", null: false
    t.integer "overall", null: false
    t.string "position", null: false
    t.datetime "updated_at", null: false
    t.integer "world_cup_year", null: false
    t.index ["country"], name: "index_football_players_on_country"
    t.index ["normalized_name", "world_cup_year"], name: "index_football_players_on_normalized_name_and_world_cup_year", unique: true
    t.index ["normalized_name"], name: "index_football_players_on_normalized_name"
    t.index ["overall"], name: "index_football_players_on_overall"
    t.index ["position"], name: "index_football_players_on_position"
    t.index ["world_cup_year"], name: "index_football_players_on_world_cup_year"
  end

  create_table "group_memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "room_player_id", null: false
    t.bigint "tournament_group_id", null: false
    t.datetime "updated_at", null: false
    t.index ["room_player_id"], name: "index_group_memberships_on_room_player_id", unique: true
    t.index ["tournament_group_id"], name: "index_group_memberships_on_tournament_group_id"
  end

  create_table "match_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "event_type", null: false
    t.bigint "football_player_id", null: false
    t.bigint "match_id", null: false
    t.integer "minute", null: false
    t.bigint "room_player_id", null: false
    t.datetime "updated_at", null: false
    t.index ["football_player_id"], name: "index_match_events_on_football_player_id"
    t.index ["match_id"], name: "index_match_events_on_match_id"
    t.index ["room_player_id"], name: "index_match_events_on_room_player_id"
  end

  create_table "matches", force: :cascade do |t|
    t.integer "away_room_player_id", null: false
    t.integer "away_score"
    t.integer "bracket_position"
    t.datetime "created_at", null: false
    t.integer "home_room_player_id", null: false
    t.integer "home_score"
    t.datetime "played_at"
    t.integer "round_number", null: false
    t.string "stage", null: false
    t.bigint "tournament_group_id"
    t.bigint "tournament_id", null: false
    t.datetime "updated_at", null: false
    t.integer "winner_room_player_id"
    t.index ["tournament_group_id"], name: "index_matches_on_tournament_group_id"
    t.index ["tournament_id", "stage", "round_number"], name: "index_matches_on_tournament_id_and_stage_and_round_number"
    t.index ["tournament_id"], name: "index_matches_on_tournament_id"
  end

  create_table "room_players", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "draft_position"
    t.string "formation"
    t.boolean "is_host", default: false, null: false
    t.string "kind", default: "human", null: false
    t.string "name", null: false
    t.bigint "room_id", null: false
    t.string "team_name"
    t.datetime "updated_at", null: false
    t.index ["room_id", "draft_position"], name: "index_room_players_on_room_id_and_draft_position", unique: true, where: "(draft_position IS NOT NULL)"
    t.index ["room_id", "kind"], name: "index_room_players_on_room_id_and_kind"
    t.index ["room_id"], name: "index_room_players_on_room_id"
  end

  create_table "rooms", force: :cascade do |t|
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.integer "current_draft_round"
    t.datetime "current_pick_expires_at"
    t.integer "current_pick_number"
    t.datetime "current_pick_started_at"
    t.bigint "current_room_player_id"
    t.datetime "draft_completed_at"
    t.datetime "draft_started_at"
    t.datetime "finished_at"
    t.boolean "hide_draft_overall", default: false, null: false
    t.integer "max_human_players", null: false
    t.string "name", null: false
    t.string "password_digest"
    t.integer "pick_time_seconds", null: false
    t.datetime "started_at"
    t.string "status", default: "waiting", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_rooms_on_code", unique: true
    t.index ["current_room_player_id"], name: "index_rooms_on_current_room_player_id"
  end

  create_table "standings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "draws", default: 0, null: false
    t.integer "goal_difference", default: 0, null: false
    t.integer "goals_against", default: 0, null: false
    t.integer "goals_for", default: 0, null: false
    t.integer "losses", default: 0, null: false
    t.integer "played", default: 0, null: false
    t.integer "points", default: 0, null: false
    t.bigint "room_player_id", null: false
    t.bigint "tournament_group_id", null: false
    t.datetime "updated_at", null: false
    t.integer "wins", default: 0, null: false
    t.index ["room_player_id"], name: "index_standings_on_room_player_id"
    t.index ["tournament_group_id", "room_player_id"], name: "index_standings_on_tournament_group_id_and_room_player_id", unique: true
    t.index ["tournament_group_id"], name: "index_standings_on_tournament_group_id"
  end

  create_table "tournament_groups", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "tournament_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tournament_id", "name"], name: "index_tournament_groups_on_tournament_id_and_name", unique: true
    t.index ["tournament_id"], name: "index_tournament_groups_on_tournament_id"
  end

  create_table "tournaments", force: :cascade do |t|
    t.integer "champion_room_player_id"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.string "current_stage", null: false
    t.string "public_slug"
    t.bigint "room_id", null: false
    t.integer "runner_up_room_player_id"
    t.datetime "started_at"
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.index ["public_slug"], name: "index_tournaments_on_public_slug", unique: true
    t.index ["room_id"], name: "index_tournaments_on_room_id", unique: true
  end

  add_foreign_key "drafted_players", "football_players"
  add_foreign_key "drafted_players", "room_players"
  add_foreign_key "drafted_players", "rooms"
  add_foreign_key "group_memberships", "room_players"
  add_foreign_key "group_memberships", "tournament_groups"
  add_foreign_key "match_events", "football_players"
  add_foreign_key "match_events", "matches"
  add_foreign_key "match_events", "room_players"
  add_foreign_key "matches", "room_players", column: "away_room_player_id"
  add_foreign_key "matches", "room_players", column: "home_room_player_id"
  add_foreign_key "matches", "room_players", column: "winner_room_player_id"
  add_foreign_key "matches", "tournament_groups"
  add_foreign_key "matches", "tournaments"
  add_foreign_key "room_players", "rooms"
  add_foreign_key "rooms", "room_players", column: "current_room_player_id"
  add_foreign_key "standings", "room_players"
  add_foreign_key "standings", "tournament_groups"
  add_foreign_key "tournament_groups", "tournaments"
  add_foreign_key "tournaments", "room_players", column: "champion_room_player_id"
  add_foreign_key "tournaments", "room_players", column: "runner_up_room_player_id"
  add_foreign_key "tournaments", "rooms"
end
