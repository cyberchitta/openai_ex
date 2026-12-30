defmodule OpenaiEx.RequestFieldsTest do
  use ExUnit.Case, async: true
  alias OpenaiEx.{Completion, Containers, ConversationItems, Conversations, Decisions, Images, Responses}
  alias OpenaiEx.Beta.Agents
  alias OpenaiEx.Beta.Agents.{Sessions, Vaults}

  @cache %{ttl: "30m"}
  @cyber %{cyber: "standard"}
  @expires %{anchor: "last_active_at", minutes: 30}
  @svg %{model: "gpt-6-luna", reasoning: %{effort: "low"}}

  @responses_create %{
    model: "m",
    input: "hi",
    background: true,
    background_options: %{completion_window: "8h", continuation_id: "c1"},
    image: %{context_compression: "auto"},
    storage_routing: %{routing_key: "k"}
  }
  @responses_compact %{
    model: "m",
    image: %{context_compression: "auto"},
    reasoning: %{effort: "low"},
    safety_identifier: "u1",
    tools: [%{type: "web_search"}]
  }
  @image_options %{
    complexity: "high",
    frame_count: 4,
    frame_duration_ms: 100,
    safety_identifier: "u1",
    svg: @svg
  }
  @session_options %{
    access_programs: @cyber,
    expires_after: @expires,
    prompt_cache_options: @cache,
    review: "auto_review",
    spend_control: %{limit: 500}
  }
  @session_create Map.merge(@session_options, %{
                    environment: %{type: "none"},
                    events: [%{type: "message", content: "hi"}],
                    stream_options: %{include_obfuscation: false}
                  })
  @agent %{model: "m", default_environment: %{type: "none"}, experimental: %{time_awareness: true}}

  for {name, fun, params} <- [
        {"responses create", &Responses.create/2, @responses_create},
        {"responses compact", &Responses.compact/2, @responses_compact},
        {"responses input_tokens", &Responses.input_tokens/2, %{model: "m", access_programs: @cyber}},
        {"completions create", &Completion.create/2, %{model: "m", seed: 1, stream_options: %{include_usage: true}}},
        {"decisions create", &Decisions.create/2, %{model: "m", prompt_cache_key: "k", prompt_cache_options: @cache}},
        {"agents create", &Agents.create/2, @agent},
        {"sessions create", &Sessions.create/2, @session_create}
      ] do
    @params params
    test "#{name} sends its new fields, and drops unknown ones" do
      assert sent_json(&unquote(fun).(&1, Map.put(@params, :unknown, 1))) == stringify(@params)
    end
  end

  test "agent and session updates send their new fields" do
    session = Map.put(@session_options, :vault_ids, ["v1"])
    assert sent_json(&Agents.update(&1, "a1", @agent)) == stringify(@agent)
    assert sent_json(&Sessions.update(&1, "s1", session)) == stringify(session)
  end

  test "request constructors keep the new fields" do
    generate = Map.put(@image_options, :prompt, "p")
    edit = Map.merge(generate, %{image: {"a.png", "A"}, encrypted_edit_state: "e", markup: {"m.png", "M"}})
    edit = Map.merge(edit, %{moderation: "low", store: true})
    assert Images.Generate.new(generate) == generate
    assert Images.Edit.new(edit) == edit
    assert Conversations.new(safety_identifier: "u1") == %{safety_identifier: "u1"}
  end

  test "lists send their new query params" do
    include = ["reasoning.encrypted_content"]

    for {fun, query} <- [
          {&Responses.input_items_list(&1, response_id: "r1", include: include), "include[]=#{include}"},
          {&ConversationItems.list(&1, "c1", %{include: include}), "include[]=#{include}"},
          {&Containers.list(&1, %{name: "n"}), "name=n"},
          {&Sessions.list(&1, %{metadata: %{"k" => "v"}}), "metadata[k]=v"},
          {&Vaults.list(&1, %{metadata: %{"k" => "v"}}), "metadata[k]=v"},
          {&Vaults.Credentials.list(&1, "v1", %{metadata: %{"k" => "v"}}), "metadata[k]=v"}
        ] do
      assert URI.decode_www_form(URI.parse(sent(fun).path).query) == query
    end
  end

  test "an image edit without an uploaded image is sent as json" do
    for source <- [%{images: [%{file_id: "f1"}], store: true}, %{previous_request_id: "req_1"}] do
      params = Map.merge(source, %{prompt: "p", svg: @svg})
      assert sent_json(&Images.edit(&1, Images.Edit.new(params))) == stringify(params)
    end
  end

  test "an image edit with an uploaded image is sent as multipart" do
    params = %{image: [{"a.png", "A"}, {"b.png", "B"}], markup: {"m.png", "M"}, prompt: "p", svg: @svg}
    request = sent(&Images.edit(&1, Images.Edit.new(params)))
    assert request.content_type =~ "multipart/form-data"

    fields = Regex.scan(~r/name="([^"]+)".*?\r\n\r\n(.*?)\r\n/s, request.body, capture: :all_but_first)

    assert Enum.sort(fields) == [
             ["image[]", "A"],
             ["image[]", "B"],
             ["markup", "M"],
             ["prompt", "p"],
             ["svg[model]", "gpt-6-luna"],
             ["svg[reasoning][effort]", "low"]
           ]
  end

  defp stringify(params), do: params |> Jason.encode!() |> Jason.decode!()

  defp sent_json(fun) do
    request = sent(fun)
    assert request.content_type == "application/json"
    Jason.decode!(request.body)
  end

  # Runs `fun` with a client for a one-request local server, and returns the request that the server got.
  defp sent(fun) do
    {:ok, listener} = :gen_tcp.listen(0, [:binary, packet: :http_bin, active: false, ip: {127, 0, 0, 1}])
    {:ok, port} = :inet.port(listener)
    server = Task.async(fn -> serve(listener) end)
    openai = OpenaiEx.new("test-token") |> OpenaiEx.with_base_url("http://127.0.0.1:#{port}")
    assert {:ok, %{}} = fun.(openai)
    Task.await(server)
  end

  defp serve(listener) do
    {:ok, socket} = :gen_tcp.accept(listener, 5_000)
    {:ok, {:http_request, _, {:abs_path, path}, _}} = :gen_tcp.recv(socket, 0, 5_000)
    headers = read_headers(socket, %{})
    :ok = :inet.setopts(socket, packet: :raw)
    body = read_body(socket, headers |> Map.get("content-length", "0") |> String.to_integer())
    :ok = :gen_tcp.send(socket, "HTTP/1.1 200 OK\r\ncontent-length: 2\r\nconnection: close\r\n\r\n{}")
    :gen_tcp.close(socket)
    %{path: path, content_type: headers["content-type"], body: body}
  end

  defp read_headers(socket, headers) do
    case :gen_tcp.recv(socket, 0, 5_000) do
      {:ok, {:http_header, _, name, _, value}} ->
        read_headers(socket, Map.put(headers, name |> to_string() |> String.downcase(), value))

      {:ok, :http_eoh} ->
        headers
    end
  end

  defp read_body(_socket, 0), do: ""

  defp read_body(socket, length) do
    {:ok, body} = :gen_tcp.recv(socket, length, 5_000)
    body
  end
end
