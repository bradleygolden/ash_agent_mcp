defmodule AshAgentMcp.Resource do
  @moduledoc """
  Ash extension that adds MCP server configuration to agent resources.
  """

  alias AshAgentMcp.DSL.AgentMcpServers

  use Spark.Dsl.Extension,
    sections: [AgentMcpServers.agent_mcp_servers()]
end
