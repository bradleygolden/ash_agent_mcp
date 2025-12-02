defmodule AshAgentMcp.Integration.OllamaMcpIntegrationTest do
  @moduledoc """
  Integration test: Agent calls MCP server tools via LLM providers.

  Run with: mix test apps/ash_agent_mcp/test/integration --only live
  Requires: OPENAI_API_KEY or ANTHROPIC_API_KEY env vars set
  """

  use ExUnit.Case, async: false

  @moduletag :integration
  @moduletag :live

  alias AshAgent.Runtime
  alias AshAgent.RuntimeRegistry

  setup_all do
    original_ash_agent_config = Application.get_env(:ash_agent, :req_llm_options, [])
    original_openai_config = Application.get_env(:req_llm, :openai, [])

    Application.put_env(:ash_agent, :req_llm_options, [])
    Application.put_env(:req_llm, :openai, [])

    {:ok, _pid} = Plug.Cowboy.http(AshAgentMcp.Test.MockMcpServer, [], port: 4125)

    on_exit(fn ->
      Plug.Cowboy.shutdown(AshAgentMcp.Test.MockMcpServer.HTTP)
      Application.put_env(:ash_agent, :req_llm_options, original_ash_agent_config)
      Application.put_env(:req_llm, :openai, original_openai_config)
    end)

    :ok
  end

  setup do
    RuntimeRegistry.register_tool_runtime(AshAgentTools.Runtime)
    :ok
  end

  defmodule TestDomain do
    use Ash.Domain, validate_config_inclusion?: false

    resources do
      allow_unregistered?(true)
    end
  end

  # OpenAI-based agent
  defmodule OpenAIMcpAgent do
    use Ash.Resource,
      domain: TestDomain,
      extensions: [AshAgent.Resource, AshAgentTools.Resource, AshAgentMcp.Resource]

    require AshAgent.Sigils
    import AshAgent.Sigils, only: [sigil_p: 2]

    resource do
      require_primary_key?(false)
    end

    agent do
      provider(:req_llm)

      client("openai:gpt-4o-mini", temperature: 0.0)

      input_schema(Zoi.object(%{task: Zoi.string()}, coerce: true))
      output_schema(Zoi.object(%{result: Zoi.string()}, coerce: true))

      instruction(~p"""
      You MUST use the available tools to complete tasks. Do not calculate or answer directly.
      Always call the appropriate tool first, then report its result.

      {{ ctx.output_format }}
      """)
    end

    agent_tools do
      max_iterations(5)
      timeout(30_000)
    end

    agent_mcp_servers do
      server :test_mcp do
        url("http://localhost:4125")
      end
    end
  end

  # Anthropic-based agent
  defmodule AnthropicMcpAgent do
    use Ash.Resource,
      domain: TestDomain,
      extensions: [AshAgent.Resource, AshAgentTools.Resource, AshAgentMcp.Resource]

    require AshAgent.Sigils
    import AshAgent.Sigils, only: [sigil_p: 2]

    resource do
      require_primary_key?(false)
    end

    agent do
      provider(:req_llm)

      client("anthropic:claude-haiku-4-5", temperature: 0.0)

      input_schema(Zoi.object(%{task: Zoi.string()}, coerce: true))
      output_schema(Zoi.object(%{result: Zoi.string()}, coerce: true))

      instruction(~p"""
      You MUST use the available tools to complete tasks. Do not calculate or answer directly.
      Always call the appropriate tool first, then report its result.

      {{ ctx.output_format }}
      """)
    end

    agent_tools do
      max_iterations(5)
      timeout(30_000)
    end

    agent_mcp_servers do
      server :test_mcp do
        url("http://localhost:4125")
      end
    end
  end

  describe "MCP tools are integrated into agent" do
    test "agent has MCP tools available" do
      assert AshAgentMcp.Resource in Spark.extensions(OpenAIMcpAgent)

      mcp_tools = AshAgentMcp.Tools.Discovery.discover_tools(OpenAIMcpAgent)
      assert length(mcp_tools) == 3
      assert Enum.any?(mcp_tools, &(&1.name == :echo))
      assert Enum.any?(mcp_tools, &(&1.name == :add))
      assert Enum.any?(mcp_tools, &(&1.name == :get_time))
    end

    test "MCP tool can be executed directly" do
      mcp_tools = AshAgentMcp.Tools.Discovery.discover_tools(OpenAIMcpAgent)
      add_tool = Enum.find(mcp_tools, &(&1.name == :add))

      {module, function, extra_args} = add_tool.function
      result = apply(module, function, [%{"a" => 7, "b" => 8} | extra_args] ++ [%{}])

      assert {:ok, %{result: "15"}} = result
    end
  end

  describe "OpenAI agent with MCP tools" do
    @tag timeout: 60_000
    @tag :openai
    test "uses MCP add tool" do
      context =
        [
          OpenAIMcpAgent.instruction(),
          OpenAIMcpAgent.user(task: "Use the add tool to calculate 10 + 32")
        ]
        |> OpenAIMcpAgent.context()

      assert {:ok, result} = Runtime.call(OpenAIMcpAgent, context)
      assert result.output.result =~ "42"
    end

    @tag timeout: 60_000
    @tag :openai
    test "uses MCP echo tool" do
      context =
        [
          OpenAIMcpAgent.instruction(),
          OpenAIMcpAgent.user(task: "Use the echo tool with message 'Hello MCP'")
        ]
        |> OpenAIMcpAgent.context()

      assert {:ok, result} = Runtime.call(OpenAIMcpAgent, context)
      assert result.output.result =~ "Hello"
    end
  end

  describe "Anthropic agent with MCP tools" do
    @tag timeout: 60_000
    @tag :anthropic
    test "uses MCP add tool" do
      context =
        [
          AnthropicMcpAgent.instruction(),
          AnthropicMcpAgent.user(task: "Use the add tool to calculate 10 + 32")
        ]
        |> AnthropicMcpAgent.context()

      assert {:ok, result} = Runtime.call(AnthropicMcpAgent, context)
      assert result.output.result =~ "42"
    end

    @tag timeout: 60_000
    @tag :anthropic
    test "uses MCP echo tool" do
      context =
        [
          AnthropicMcpAgent.instruction(),
          AnthropicMcpAgent.user(task: "Use the echo tool with message 'Hello MCP'")
        ]
        |> AnthropicMcpAgent.context()

      assert {:ok, result} = Runtime.call(AnthropicMcpAgent, context)
      assert result.output.result =~ "Hello"
    end
  end
end
