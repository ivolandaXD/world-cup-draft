class CampaignsController < ApplicationController
  include RoomScoped

  before_action :set_room
  before_action :require_room_membership!
  before_action :set_tournament, only: [ :show, :reveal ]

  def show
    @current_room_player = current_room_player
    @group_snapshots = CampaignService.all_group_snapshots(@tournament) if @tournament

    if @room.draft_completed? && @tournament.nil?
      redirect_to tournament_room_path(@room.code)
      return
    end

    unless @room.tournament? || @room.tournament_completed?
      redirect_to draft_room_path(@room.code), alert: "A campanha ainda não está disponível."
    end
  end

  def reveal
    unless current_room_player&.is_host?
      respond_to do |format|
        format.turbo_stream { head :forbidden }
        format.html { redirect_to campaign_room_path(@room.code), alert: "Apenas o criador da sala pode revelar jogos." }
      end
      return
    end

    unless @tournament&.active?
      redirect_to campaign_room_path(@room.code), alert: "O torneio já foi concluído."
      return
    end

    result = CampaignService.reveal_next!(tournament: @tournament)

    unless result.success?
      redirect_to campaign_room_path(@room.code), alert: result.error
      return
    end

    respond_to do |format|
      format.turbo_stream { head :ok }
      format.html { redirect_to campaign_room_path(@room.code) }
    end
  end

  private

  def set_tournament
    return unless @room.tournament? || @room.tournament_completed?

    @tournament = Tournament.includes(
      tournament_groups: [ :standings, { group_memberships: :room_player } ],
      matches: [ :match_events, :home_room_player, :away_room_player, :tournament_group ]
    ).find_by(room_id: @room.id)
  end
end
