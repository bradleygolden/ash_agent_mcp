defmodule AshAgentMcp.Integration.McpTools.ReqLLM.AnthropicTest do
  @moduledoc """
  Integration test: Agent calls MCP server tools via Anthropic LLM provider.

  Requires: ANTHROPIC_API_KEY env var set
  """

  use AshAgentMcp.IntegrationCase, backend: :req_llm, provider: :anthropic

  alias AshAgent.Runtime
  alias AshAgent.RuntimeRegistry

  setup_all do
    original_ash_agent_config = Application.get_env(:ash_agent, :req_llm_options, [])
    original_openai_config = Application.get_env(:req_llm, :openai, [])

    Application.put_env(:ash_agent, :req_llm_options, [])
    Application.put_env(:req_llm, :openai, [])

    {:ok, _pid} = Plug.Cowboy.http(AshAgentMcp.Test.MockMcpServer, [], port: 4126)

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
    @moduledoc false
    use Ash.Domain, validate_config_inclusion?: false

    resources do
      allow_unregistered?(true)
    end
  end

  defmodule TestAgent do
    @moduledoc false
    use Ash.Resource,
      domain: AshAgentMcp.Integration.McpTools.ReqLLM.AnthropicTest.TestDomain,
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
        url("http://localhost:4126")
      end
    end
  end

  describe "Anthropic agent with MCP tools" do
    @tag timeout: 60_000
    test "uses MCP add tool" do
      context =
        [
          TestAgent.instruction(),
          TestAgent.user(task: "Use the add tool to calculate 10 + 32")
        ]
        |> TestAgent.context()

      assert {:ok, result} = Runtime.call(TestAgent, context)
      assert result.output.result =~ "42"
    end

    @tag timeout: 60_000
    test "uses MCP echo tool" do
      context =
        [
          TestAgent.instruction(),
          TestAgent.user(task: "Use the echo tool with message 'Hello MCP'")
        ]
        |> TestAgent.context()

      assert {:ok, result} = Runtime.call(TestAgent, context)
      assert result.output.result =~ "Hello"
    end
  end
end
