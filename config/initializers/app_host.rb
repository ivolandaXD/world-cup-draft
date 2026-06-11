# Centralizes public URL host/protocol for share links, mailers, and ActionCable.
# APP_HOST format: hostname only or hostname:port (no protocol), e.g. "draft.example.com" or "localhost:3000"
module AppHost
  module_function

  def hostname
    ENV.fetch("APP_HOST", "localhost:3000").sub(%r{\Ahttps?://}, "")
  end

  def protocol
    ENV.fetch("APP_PROTOCOL") { Rails.env.production? ? "https" : "http" }
  end

  def url_options
    host, port = hostname.split(":", 2)
    options = { host: host, protocol: protocol }
    options[:port] = port.to_i if port.present?
    options
  end

  def cable_allowed_origins
    host = hostname
    [
      "#{protocol}://#{host}",
      "https://#{host}",
      "http://#{host}"
    ].uniq
  end
end
