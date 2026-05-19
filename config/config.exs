import Config

config :logger, :default_formatter,
  format: "$time [$level] $metadata$message\n",
  metadata: [:application, :module]

config :hailer_core, ecto_repos: [Hailer.Repo]

# Force local build of bz2_ex's Rust NIF — upstream is missing the
# aarch64-apple-darwin precompiled artifact. Remove this when the
# upstream release has the binary uploaded.
config :rustler_precompiled, :force_build, bz2_ex: true

import_config "#{config_env()}.exs"
