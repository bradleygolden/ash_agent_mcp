defmodule AshAgentMcp.ProtocolTest do
  use ExUnit.Case, async: true

  alias AshAgentMcp.Protocol

  describe "encode_request/3" do
    test "encodes valid JSON-RPC 2.0 request" do
      result = Protocol.encode_request("tools/list", %{}, "test-id")

      assert result == %{
               "jsonrpc" => "2.0",
               "method" => "tools/list",
               "params" => %{},
               "id" => "test-id"
             }
    end

    test "includes params in request" do
      params = %{name: "my_tool", arguments: %{query: "test"}}
      result = Protocol.encode_request("tools/call", params, "test-id")

      assert result["params"] == params
    end
  end

  describe "decode_response/1" do
    test "decodes successful response" do
      response = %{"result" => %{"tools" => []}}
      assert {:ok, %{"tools" => []}} = Protocol.decode_response(response)
    end

    test "decodes error response" do
      response = %{"error" => %{"code" => -32_600, "message" => "Invalid request", "data" => nil}}

      assert {:error, {:mcp_error, -32_600, "Invalid request", nil}} =
               Protocol.decode_response(response)
    end

    test "handles invalid response format" do
      response = %{"unexpected" => "format"}
      assert {:error, {:invalid_response, ^response}} = Protocol.decode_response(response)
    end
  end

  describe "generate_id/0" do
    test "generates unique IDs" do
      id1 = Protocol.generate_id()
      id2 = Protocol.generate_id()

      assert is_binary(id1)
      assert is_binary(id2)
      assert id1 != id2
    end

    test "generates 32-character hex string" do
      id = Protocol.generate_id()
      assert String.length(id) == 32
      assert String.match?(id, ~r/^[0-9a-f]+$/)
    end
  end
end
