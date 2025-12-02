defmodule AshAgentMcp.Test.MockMcpServer do
  @moduledoc """
  A mock MCP server for integration testing.

  Implements the MCP JSON-RPC protocol over HTTP.
  """

  use Plug.Router

  plug(Plug.Parsers,
    parsers: [:json],
    json_decoder: Jason
  )

  plug(:match)
  plug(:dispatch)

  @tools [
    %{
      "name" => "echo",
      "description" => "Echoes back the input message",
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "message" => %{"type" => "string", "description" => "Message to echo"}
        },
        "required" => ["message"]
      }
    },
    %{
      "name" => "add",
      "description" => "Adds two numbers together",
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{
          "a" => %{"type" => "number", "description" => "First number"},
          "b" => %{"type" => "number", "description" => "Second number"}
        },
        "required" => ["a", "b"]
      }
    },
    %{
      "name" => "get_time",
      "description" => "Returns the current server time",
      "inputSchema" => %{
        "type" => "object",
        "properties" => %{}
      }
    }
  ]

  post "/" do
    case conn.body_params do
      %{"jsonrpc" => "2.0", "method" => method, "params" => params, "id" => id} ->
        result = handle_method(method, params)
        send_response(conn, id, result)

      %{"jsonrpc" => "2.0", "method" => method, "id" => id} ->
        result = handle_method(method, %{})
        send_response(conn, id, result)

      _ ->
        send_error(conn, nil, -32_600, "Invalid Request")
    end
  end

  match _ do
    send_resp(conn, 404, "Not found")
  end

  defp handle_method("tools/list", _params) do
    {:ok, %{"tools" => @tools}}
  end

  defp handle_method("tools/call", %{"name" => "echo", "arguments" => %{"message" => msg}}) do
    {:ok, %{"content" => [%{"type" => "text", "text" => msg}]}}
  end

  defp handle_method("tools/call", %{"name" => "add", "arguments" => %{"a" => a, "b" => b}}) do
    {:ok, %{"content" => [%{"type" => "text", "text" => "#{a + b}"}]}}
  end

  defp handle_method("tools/call", %{"name" => "get_time", "arguments" => _}) do
    time = DateTime.utc_now() |> DateTime.to_iso8601()
    {:ok, %{"content" => [%{"type" => "text", "text" => time}]}}
  end

  defp handle_method("tools/call", %{"name" => name}) do
    {:error, -32_602, "Unknown tool: #{name}"}
  end

  defp handle_method(method, _params) do
    {:error, -32_601, "Method not found: #{method}"}
  end

  defp send_response(conn, id, {:ok, result}) do
    response = Jason.encode!(%{"jsonrpc" => "2.0", "result" => result, "id" => id})

    conn
    |> put_resp_content_type("application/json")
    |> send_resp(200, response)
  end

  defp send_response(conn, id, {:error, code, message}) do
    send_error(conn, id, code, message)
  end

  defp send_error(conn, id, code, message) do
    response =
      Jason.encode!(%{
        "jsonrpc" => "2.0",
        "error" => %{"code" => code, "message" => message},
        "id" => id
      })

    conn
    |> put_resp_content_type("application/json")
    |> send_resp(200, response)
  end
end
