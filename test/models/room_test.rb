require "test_helper"

class RoomTest < ActiveSupport::TestCase
  test "requires name" do
    room = Room.new(code: "ABC123", status: :waiting, max_human_players: 4, pick_time_seconds: 40)

    assert_not room.valid?
    assert_includes room.errors[:name], "can't be blank"
  end

  test "requires unique code" do
    Room.create!(name: "Sala 1", code: "UNIQUE", status: :waiting, max_human_players: 4, pick_time_seconds: 40)
    duplicate = Room.new(name: "Sala 2", code: "UNIQUE", status: :waiting, max_human_players: 4, pick_time_seconds: 40)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:code], "has already been taken"
  end

  test "validates max_human_players range" do
    room = Room.new(name: "Sala", code: "RANGE1", status: :waiting, max_human_players: 1, pick_time_seconds: 40)

    assert_not room.valid?
    assert_includes room.errors[:max_human_players], "must be greater than or equal to 2"

    room.max_human_players = 9
    assert_not room.valid?
    assert_includes room.errors[:max_human_players], "must be less than or equal to 8"
  end

  test "validates pick_time_seconds inclusion" do
    room = Room.new(name: "Sala", code: "TIME01", status: :waiting, max_human_players: 4, pick_time_seconds: 30)

    assert_not room.valid?
    assert_includes room.errors[:pick_time_seconds], "is not included in the list"
  end

  test "private room when password is set" do
    room = Room.create!(
      name: "Privada",
      code: "PRIV01",
      status: :waiting,
      max_human_players: 4,
      pick_time_seconds: 40,
      password: "segredo"
    )

    assert room.private_room?
    assert_not room.public_room?
    assert room.authenticate("segredo")
  end

  test "public room without password" do
    room = Room.create!(name: "Pública", code: "PUBL01", status: :waiting, max_human_players: 4, pick_time_seconds: 40)

    assert room.public_room?
    assert_not room.private_room?
  end
end
