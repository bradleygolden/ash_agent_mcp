defmodule AshAgentMcp do
  @moduledoc """
  MCP (Model Context Protocol) client integration for Ash Agent.

  This package enables Ash agents to connect to external MCP servers and use
  their tools. MCP tools appear as regular tools to the agent, seamlessly
  integrated with local tools defined in `agent_tools`.

  ## Usage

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

  ## Authentication

  MCP servers can be configured with bearer token authentication:

      auth {:bearer, {:env, "API_KEY"}}     # From environment variable
      auth {:bearer, "literal-token"}        # Literal value (not recommended)
      auth :none                             # No authentication

  """

  alias AshAgentMcp.Client

  defdelegate list_tools(url, opts \\ []), to: Client
  defdelegate call_tool(url, tool_name, arguments, opts \\ []), to: Client
end
