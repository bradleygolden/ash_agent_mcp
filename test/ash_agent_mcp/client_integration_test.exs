defmodule AshAgentMcp.ClientIntegrationTest do
  use ExUnit.Case

  @moduletag :integration

  alias AshAgentMcp.Client

  setup_all do
    {:ok, _pid} = Plug.Cowboy.http(AshAgentMcp.Test.MockMcpServer, [], port: 4123)

    on_exit(fn ->
      Plug.Cowboy.shutdown(AshAgentMcp.Test.MockMcpServer.HTTP)
    end)

    :ok
  end

  @server_url "http://localhost:4123"

  describe "list_tools/2" do
    test "fetches tools from MCP server" do
      assert {:ok, %{"tools" => tools}} = Client.list_tools(@server_url)

      assert length(tools) == 3
      assert Enum.any?(tools, &(&1["name"] == "echo"))
      assert Enum.any?(tools, &(&1["name"] == "add"))
      assert Enum.any?(tools, &(&1["name"] == "get_time"))
    end

    test "tools have required fields" do
      {:ok, %{"tools" => tools}} = Client.list_tools(@server_url)

      for tool <- tools do
        assert Map.has_key?(tool, "name")
        assert Map.has_key?(tool, "description")
        assert Map.has_key?(tool, "inputSchema")
      end
    end
  end

  describe "call_tool/4" do
    test "calls echo tool" do
      assert {:ok, result} = Client.call_tool(@server_url, "echo", %{"message" => "Hello MCP!"})

      assert %{"content" => [%{"type" => "text", "text" => "Hello MCP!"}]} = result
    end

    test "calls add tool" do
      assert {:ok, result} = Client.call_tool(@server_url, "add", %{"a" => 5, "b" => 3})

      assert %{"content" => [%{"type" => "text", "text" => "8"}]} = result
    end

    test "calls get_time tool" do
      assert {:ok, result} = Client.call_tool(@server_url, "get_time", %{})

      assert %{"content" => [%{"type" => "text", "text" => time}]} = result
      assert {:ok, _, _} = DateTime.from_iso8601(time)
    end

    test "returns error for unknown tool" do
      assert {:error, {:mcp_error, -32_602, message, _}} =
               Client.call_tool(@server_url, "unknown_tool", %{})

      assert message =~ "Unknown tool"
    end
  end

  describe "authentication" do
    test "sends bearer token from env" do
      System.put_env("TEST_MCP_TOKEN", "test-token-123")

      on_exit(fn ->
        System.delete_env("TEST_MCP_TOKEN")
      end)

      assert {:ok, _} =
               Client.list_tools(@server_url, auth: {:bearer, {:env, "TEST_MCP_TOKEN"}})
    end

    test "works without authentication" do
      assert {:ok, _} = Client.list_tools(@server_url, auth: :none)
    end
  end
end
