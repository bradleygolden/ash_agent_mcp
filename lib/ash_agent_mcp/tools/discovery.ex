defmodule AshAgentMcp.Tools.Discovery do
  @moduledoc """
  Discovers and fetches tools from MCP servers.
  """

  alias AshAgentMcp.{Client, Info}
  alias AshAgentMcp.Tools.Adapter

  def discover_tools(resource) do
    resource
    |> Info.mcp_servers()
    |> Enum.flat_map(&fetch_server_tools/1)
  end

  def fetch_server_tools(server_config) do
    case Client.list_tools(server_config.url,
           auth: server_config.auth,
           request_timeout: server_config.request_timeout
         ) do
      {:ok, %{"tools" => tools}} ->
        Enum.map(tools, &Adapter.to_tool_definition(&1, server_config))

      {:ok, _} ->
        []

      {:error, reason} ->
        require Logger

        Logger.warning(
          "Failed to fetch tools from MCP server #{server_config.name}: #{inspect(reason)}"
        )

        []
    end
  end
end
