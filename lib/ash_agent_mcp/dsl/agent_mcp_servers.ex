defmodule AshAgentMcp.DSL.AgentMcpServers do
  @moduledoc """
  DSL for configuring MCP server connections.
  """

  defmodule ServerConfig do
    @moduledoc false
    defstruct [
      :name,
      :url,
      :auth,
      :request_timeout,
      :tool_prefix,
      :__spark_metadata__
    ]
  end

  @server %Spark.Dsl.Entity{
    name: :server,
    describe: """
    Configure an MCP server connection.

    Tools from the MCP server will be automatically discovered and made available
    to the agent alongside local tools.
    """,
    examples: [
      """
      server :neon do
        url "https://mcp.neon.tech/sse"
        auth {:bearer, {:env, "NEON_API_KEY"}}
      end
      """
    ],
    target: ServerConfig,
    args: [:name],
    schema: [
      name: [
        type: :atom,
        required: true,
        doc: "Unique identifier for this MCP server connection"
      ],
      url: [
        type: :string,
        required: true,
        doc: "MCP server URL (must support HTTP/SSE transport)"
      ],
      auth: [
        type: :any,
        default: :none,
        doc: """
        Authentication configuration. Supported formats:
        - `:none` - No authentication
        - `{:bearer, token}` - Bearer token (literal string)
        - `{:bearer, {:env, "VAR"}}` - Bearer token from environment variable
        """
      ],
      request_timeout: [
        type: :pos_integer,
        default: 30_000,
        doc: "Request timeout in milliseconds"
      ],
      tool_prefix: [
        type: {:or, [:string, :atom, nil]},
        default: nil,
        doc: "Prefix for tool names to avoid collisions (e.g., 'neon_')"
      ]
    ]
  }

  @agent_mcp_servers %Spark.Dsl.Section{
    name: :agent_mcp_servers,
    describe: """
    Configure MCP (Model Context Protocol) servers for remote tool access.

    MCP servers expose tools that can be called by the agent. Tools are automatically
    discovered via the `tools/list` method and integrated with local tools.
    """,
    examples: [
      """
      agent_mcp_servers do
        server :neon do
          url "https://mcp.neon.tech/sse"
          auth {:bearer, {:env, "NEON_API_KEY"}}
        end

        server :supabase do
          url "https://mcp.supabase.com/sse"
          auth {:bearer, {:env, "SUPABASE_KEY"}}
          tool_prefix "supabase_"
        end
      end
      """
    ],
    entities: [@server]
  }

  def agent_mcp_servers, do: @agent_mcp_servers
end
