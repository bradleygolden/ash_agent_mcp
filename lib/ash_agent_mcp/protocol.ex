defmodule AshAgentMcp.Protocol do
  @moduledoc """
  JSON-RPC 2.0 protocol encoding/decoding for MCP communication.
  """

  def encode_request(method, params, id) do
    %{
      "jsonrpc" => "2.0",
      "method" => method,
      "params" => params,
      "id" => id
    }
  end

  def decode_response(%{"result" => result}), do: {:ok, result}

  def decode_response(%{"error" => error}) do
    {:error, {:mcp_error, error["code"], error["message"], error["data"]}}
  end

  def decode_response(response) do
    {:error, {:invalid_response, response}}
  end

  def generate_id do
    :crypto.strong_rand_bytes(16) |> Base.encode16(case: :lower)
  end
end
