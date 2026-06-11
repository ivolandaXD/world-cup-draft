# frozen_string_literal: true

bootstrap_stylesheets = File.join(Gem.loaded_specs["bootstrap"].full_gem_path, "assets/stylesheets")

Rails.application.config.dartsass.build_options.concat([
  "--load-path=#{bootstrap_stylesheets}",
  # Bootstrap 5.3 still uses legacy Sass @import internally — hide dependency noise.
  "--quiet-deps",
  "--silence-deprecation=import",
  "--silence-deprecation=global-builtin",
  "--silence-deprecation=color-functions",
  "--silence-deprecation=if-function"
])
