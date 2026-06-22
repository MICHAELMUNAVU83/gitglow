import Config

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :gitglow, GitglowWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "aIZU0+iCCsc3NWqSZgI2xd7kA5/BcI9d2D6F24H2jCdMbrNEdbv9ERhq30s/g9y2",
  server: false

# In test we don't send emails
config :gitglow, Gitglow.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true
