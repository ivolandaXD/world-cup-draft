class ShareResultService
  class << self
    def ensure_public_slug!(tournament)
      return tournament.public_slug if tournament.public_slug.present?

      raise ArgumentError, "O torneio ainda não foi concluído." unless tournament.completed?

      slug = nil
      10.times do
        candidate = "world-cup-draft-#{SecureRandom.hex(4)}"
        next if Tournament.exists?(public_slug: candidate)

        tournament.update!(public_slug: candidate)
        slug = candidate
        break
      end

      raise "Não foi possível gerar um slug público único." if slug.nil?

      slug
    end

    def public_result_path(tournament)
      slug = ensure_public_slug!(tournament)
      Rails.application.routes.url_helpers.public_result_path(slug: slug)
    end

    def public_result_url(tournament)
      slug = tournament.public_slug.presence || ensure_public_slug!(tournament)
      Rails.application.routes.url_helpers.public_result_url(slug: slug, **AppHost.url_options)
    end
  end
end
