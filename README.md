# AshAgentMcp

MCP (Model Context Protocol) client integration for Ash Agent.

This package enables Ash agents to connect to external MCP servers and use their tools.
MCP tools appear as regular tools to the agent, seamlessly integrated with local tools.

## Installation

Add `ash_agent_mcp` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:ash_agent_mcp, "~> 0.1.0"}
  ]
end
```

## Usage

```elixir
defmodule MyApp.DatabaseAgent do
  use Ash.Resource,
    domain: MyApp.Agents,
    extensions: [AshAgent.Resource, AshAgentTools.Resource, AshAgentMcp.Resource]

  agent do
    client "anthropic:claude-sonnet-4-20250514"
    instruction "You have access to database tools."
  end

  agent_mcp_servers do
    server :neon do
      url "https://mcp.neon.tech/sse"
      auth {:bearer, {:env, "NEON_API_KEY"}}
    end
  end
end
```

## Authentication

MCP servers can be configured with bearer token authentication:

```elixir
# From environment variable
auth {:bearer, {:env, "API_KEY"}}

# Literal value (not recommended for production)
auth {:bearer, "your-token"}

# No authentication
auth :none
```

## License

MIT
