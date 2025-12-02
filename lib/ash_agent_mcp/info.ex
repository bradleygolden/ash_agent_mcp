defmodule AshAgentMcp.Info do
  @moduledoc """
  Introspection helpers for AshAgentMcp extensions.
  """

  use Spark.InfoGenerator, extension: AshAgentMcp.Resource, sections: [:agent_mcp_servers]

  alias AshAgentMcp.DSL.AgentMcpServers.ServerConfig
  alias Spark.Dsl.Extension

  def mcp_servers(resource) do
    resource
    |> Extension.get_entities([:agent_mcp_servers])
    |> Enum.filter(&match?(%ServerConfig{}, &1))
  end

  def mcp_server(resource, name) do
    resource
    |> mcp_servers()
    |> Enum.find(&(&1.name == name))
  end
end
