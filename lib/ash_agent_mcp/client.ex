defmodule AshAgentMcp.Client do
  @moduledoc """
  HTTP/SSE client for communicating with MCP servers.
  """

  alias AshAgentMcp.Protocol

  def list_tools(url, opts \\ []) do
    request(url, "tools/list", %{}, opts)
  end

  def call_tool(url, tool_name, arguments, opts \\ []) do
    request(url, "tools/call", %{name: tool_name, arguments: arguments}, opts)
  end

  defp request(url, method, params, opts) do
    headers = build_headers(opts[:auth])
    body = Protocol.encode_request(method, params, Protocol.generate_id())
    timeout = opts[:request_timeout] || 30_000

    case Req.post(url, json: body, headers: headers, receive_timeout: timeout) do
      {:ok, %{status: 200, body: response}} ->
        Protocol.decode_response(response)

      {:ok, %{status: status, body: body}} ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, {:request_failed, reason}}
    end
  end

  defp build_headers(nil), do: [{"content-type", "application/json"}]
  defp build_headers(:none), do: [{"content-type", "application/json"}]

  defp build_headers({:bearer, {:env, var_name}}) do
    case System.get_env(var_name) do
      nil -> [{"content-type", "application/json"}]
      token -> [{"content-type", "application/json"}, {"authorization", "Bearer #{token}"}]
    end
  end

  defp build_headers({:bearer, token}) when is_binary(token) do
    [{"content-type", "application/json"}, {"authorization", "Bearer #{token}"}]
  end

  defp build_headers(_), do: [{"content-type", "application/json"}]
end
