defmodule AshAgentMcp.Tools.Adapter do
  @moduledoc """
  Converts MCP tool definitions to AshAgentTools.DSL.Tools.ToolDefinition format.
  """

  alias AshAgentMcp.Client

  def to_tool_definition(mcp_tool, server_config) do
    name = build_tool_name(mcp_tool["name"], server_config.tool_prefix)

    %AshAgentTools.DSL.Tools.ToolDefinition{
      name: name,
      description: mcp_tool["description"],
      input_schema: mcp_tool["inputSchema"],
      output_schema: nil,
      action: nil,
      function: {__MODULE__, :execute_mcp_tool, [server_config, mcp_tool["name"]]},
      config: [],
      __spark_metadata__: nil
    }
  end

  def execute_mcp_tool(args, server_config, tool_name, _context) do
    case Client.call_tool(
           server_config.url,
           tool_name,
           args,
           auth: server_config.auth,
           request_timeout: server_config.request_timeout
         ) do
      {:ok, %{"content" => content}} ->
        {:ok, extract_content(content)}

      {:ok, result} ->
        {:ok, result}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp extract_content(content) when is_list(content) do
    text =
      content
      |> Enum.filter(&(&1["type"] == "text"))
      |> Enum.map_join("\n", & &1["text"])

    %{result: text}
  end

  defp extract_content(content), do: %{result: content}

  # Tool names come from MCP server configurations controlled by the developer
  # sobelow_skip ["DOS.StringToAtom"]
  defp build_tool_name(name, nil), do: String.to_atom(name)

  # sobelow_skip ["DOS.StringToAtom"]
  defp build_tool_name(name, prefix) when is_binary(prefix) do
    String.to_atom("#{prefix}#{name}")
  end

  # sobelow_skip ["DOS.StringToAtom"]
  defp build_tool_name(name, prefix) when is_atom(prefix) do
    String.to_atom("#{prefix}#{name}")
  end
end
