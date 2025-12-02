import Config

config :ash, :validate_domain_resource_inclusion?, false

config :ash_agent, :req_llm_options, []

config :req_llm, :openai, []
config :req_llm, :anthropic, []

config :logger, level: :error
