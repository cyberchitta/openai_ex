defmodule OpenaiEx.HttpSse do
  @moduledoc false
  alias OpenaiEx.HttpFinch
  alias OpenaiEx.Error
  require Logger

  # based on
  # https://gist.github.com/zachallaun/88aed2a0cef0aed6d68dcc7c12531649
  # and
  # https://html.spec.whatwg.org/multipage/server-sent-events.html#parsing-an-event-stream

  def post(openai = %OpenaiEx{}, url, json: json) do
    openai |> stream_request(HttpFinch.build_post(openai, url, json: json))
  end

  def get(openai = %OpenaiEx{}, url) do
    openai |> stream_request(HttpFinch.build_get(openai, url))
  end

  defp stream_request(openai, request) do
    me = self()
    ref = make_ref()
    task = Task.async(fn -> finch_stream(openai, request, me, ref) end)
    result = build_sse_stream(openai, task, request, ref)
    unless match?({:ok, %{task_pid: _}}, result), do: Task.shutdown(task)
    result
  end

  def cancel_request(task_pid) when is_pid(task_pid) do
    send(task_pid, :cancel_request)
  end

  defp build_sse_stream(openai, task, request, ref) do
    with {:ok, status} <- receive_with_timeout(ref, :status, openai.receive_timeout),
         {:ok, headers} <- receive_with_timeout(ref, :headers, openai.receive_timeout) do
      if status in 200..299 do
        stream_receiver = create_stream_receiver(ref, openai.stream_timeout)
        body_stream = Stream.resource(&init_stream/0, stream_receiver, end_stream(task))
        {:ok, %{status: status, headers: headers, body_stream: body_stream, task_pid: task.pid}}
      else
        with {:ok, body} <- extract_error(ref, "", openai.receive_timeout) do
          response = %{status: status, headers: headers, body: body}
          {:error, Error.status_error(status, response, body)}
        else
          error_result -> handle_receive_error(error_result, request)
        end
      end
    else
      error_result -> handle_receive_error(error_result, request)
    end
  end

  defp handle_receive_error(error_result, request) do
    case error_result do
      :error -> {:error, Error.api_timeout_error(request)}
      {:error, {:stream_error, exception}} -> HttpFinch.to_error(exception, request)
    end
  end

  defp finch_stream(openai = %OpenaiEx{}, request, me, ref) do
    try do
      case HttpFinch.stream(request, openai, create_chunk_sender(me, ref)) do
        {:ok, _acc} -> send(me, {:done, ref})
        {:error, exception, _acc} -> send(me, {:stream_error, exception, ref})
      end
    catch
      :throw, :cancel_request -> {:exception, :cancel_request}
    end
  end

  defp create_chunk_sender(me, ref) do
    fn chunk, _acc ->
      receive do
        :cancel_request ->
          send(me, {:canceled, ref})
          throw(:cancel_request)
      after
        0 -> send(me, {:chunk, chunk, ref})
      end
    end
  end

  defp receive_with_timeout(ref, type, timeout) do
    receive do
      {:chunk, {^type, value}, ^ref} -> {:ok, value}
      {:stream_error, exception, ^ref} -> {:error, {:stream_error, exception}}
    after
      timeout -> :error
    end
  end

  # The text of the unfinished event, with every line ending as "\n", and whether the last chunk ended in "\r".
  @doc false
  def init_stream, do: {"", false}

  defp create_stream_receiver(ref, timeout) do
    fn acc = {buffer, _after_cr?} ->
      receive do
        {:chunk, {:data, evt_data}, ^ref} ->
          {events, next_acc} = extract_events(evt_data, acc)
          {[events], next_acc}

        # some 3rd party providers seem to be ending the stream with eof,
        # rather than 2 line terminators. Hopefully those will be fixed and this
        # can be removed in the future
        {:done, ^ref} when buffer == "data: [DONE]" ->
          Logger.warning("\"data: [DONE]\" should be followed by 2 line terminators")
          {:halt, acc}

        {:done, ^ref} ->
          {:halt, acc}

        {:stream_error, exception, ^ref} ->
          Logger.warning("Finch stream error: #{inspect(exception)}")
          {:halt, {:exception, {:stream_error, exception}}}

        {:canceled, ^ref} ->
          Logger.info("Request canceled by user")
          {:halt, {:exception, :canceled}}
      after
        timeout ->
          Logger.warning("Stream timeout after #{timeout}ms")
          {:halt, {:exception, :timeout}}
      end
    end
  end

  defp end_stream(task) do
    fn acc ->
      try do:
            (case acc do
               {:exception, :timeout} -> raise(Error.sse_timeout_error())
               {:exception, :canceled} -> raise(Error.sse_user_cancellation())
               {:exception, {:stream_error, exception}} -> raise(HttpFinch.to_error!(exception, nil))
               _ -> :ok
             end),
          after: Task.shutdown(task)
    end
  end

  @doc false
  def extract_events(chunk, {buffer, after_cr?}) do
    {data, after_cr?} = normalize_eols(chunk, after_cr?)
    all_data = buffer <> data

    if String.contains?(all_data, "\n\n") do
      {remaining, lines} = extract_lines(all_data)
      {process_fields(lines), {remaining, after_cr?}}
    else
      {[], {all_data, after_cr?}}
    end
  end

  # A "\r" ends its line at once, so an event is never held back. If a "\n" opens the next chunk, it is
  # the rest of a "\r\n" and is dropped.
  defp normalize_eols("", after_cr?), do: {"", after_cr?}
  defp normalize_eols("\n" <> rest, true), do: normalize_eols(rest, false)

  defp normalize_eols(chunk, _after_cr?) do
    {String.replace(chunk, ["\r\n", "\r"], "\n"), String.ends_with?(chunk, "\r")}
  end

  defp extract_lines(data) do
    lines = String.split(data, "\n\n")
    if String.ends_with?(data, "\n\n"), do: {"", lines}, else: List.pop_at(lines, -1)
  end

  defp process_fields(lines) do
    lines
    |> Enum.map(&extract_field/1)
    |> Enum.filter(&data?/1)
    |> Enum.map(&to_json/1)
  end

  defp to_json(field) do
    case field do
      %{data: data} ->
        %{data: Jason.decode!(data)}

      %{eventType: value} ->
        [event_id, data] = String.split(value, "\ndata: ", parts: 2)
        %{event: event_id, data: Jason.decode!(data)}
    end
  end

  defp data?(field) do
    case field do
      %{data: "[DONE]"} -> false
      %{data: _} -> true
      %{eventType: "done\ndata: [DONE]"} -> false
      %{eventType: _} -> true
      _ -> false
    end
  end

  defp extract_field(line) do
    [name | rest] = String.split(line, ":", parts: 2)
    value = Enum.join(rest, "") |> String.replace_prefix(" ", "")

    case name do
      "data" -> %{data: value}
      "event" -> %{eventType: value}
      "id" -> %{lastEventId: value}
      "retry" -> %{retry: value}
      _ -> nil
    end
  end

  defp extract_error(ref, acc, timeout) do
    receive do
      {:chunk, {:data, chunk}, ^ref} -> extract_error(ref, acc <> chunk, timeout)
      {:done, ^ref} -> {:ok, Jason.decode!(acc)}
      {:stream_error, exception, ^ref} -> {:error, {:stream_error, exception}}
    after
      timeout -> :error
    end
  end
end
