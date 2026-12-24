defmodule OpenaiEx.HttpSseTest do
  use ExUnit.Case, async: true
  alias OpenaiEx.HttpSse

  @data_stream ~s(data: {"n":1}\n\ndata: {"n":2}\n\ndata: {"s":"é"}\n\ndata: [DONE]\n\n)
  @data_events [%{data: %{"n" => 1}}, %{data: %{"n" => 2}}, %{data: %{"s" => "é"}}]

  @event_stream ~s(event: a\ndata: {"n":1}\n\nevent: b\ndata: {"n":2}\n\nevent: done\ndata: [DONE]\n\n)
  @event_events [%{event: "a", data: %{"n" => 1}}, %{event: "b", data: %{"n" => 2}}]

  for {name, eol} <- [{"\\n", "\n"}, {"\\r\\n", "\r\n"}, {"\\r", "\r"}],
      {kind, stream, events} <- [
        {"data lines", @data_stream, @data_events},
        {"event and data lines", @event_stream, @event_events}
      ] do
    @stream_text String.replace(stream, "\n", eol)
    @events events

    test "#{name} stream of #{kind}, split at every byte" do
      for i <- 0..byte_size(@stream_text) do
        <<head::binary-size(i), tail::binary>> = @stream_text
        assert {i, parse([head, tail])} == {i, @events}
      end
    end

    test "#{name} stream of #{kind}, one byte per chunk" do
      assert parse(for <<b <- @stream_text>>, do: <<b>>) == @events
    end
  end

  test "an event is returned with the chunk that completes it" do
    for eol <- ["\n", "\r\n", "\r"] do
      {events, state} = HttpSse.extract_events("data: 1#{eol}#{eol}data: 2#{eol}", HttpSse.init_stream())
      assert events == [%{data: 1}]
      assert {[%{data: 2}], _} = HttpSse.extract_events(eol, state)
    end
  end

  test "every line of an event is read, in any order" do
    for {event, expected} <- [
          {~s(id: 1\ndata: {"n":1}\n\n), [%{data: %{"n" => 1}}]},
          {~s(: ping\ndata: {"n":1}\n\n), [%{data: %{"n" => 1}}]},
          {~s(data: {"n":1}\nid: 1\nretry: 5\n\n), [%{data: %{"n" => 1}}]},
          {~s(id: 1\nevent: a\nretry: 5\ndata: {"n":1}\n\n), [%{event: "a", data: %{"n" => 1}}]},
          {~s(data: {"n":1}\nevent: a\n\n), [%{event: "a", data: %{"n" => 1}}]},
          {~s(event:a\ndata:{"n":1}\n\n), [%{event: "a", data: %{"n" => 1}}]},
          {~s(data: {"n":\ndata: 1}\n\n), [%{data: %{"n" => 1}}]},
          {~s(\n\n\ndata: {"n":1}\n\n), [%{data: %{"n" => 1}}]},
          {~s(: ping\n\n), []},
          {~s(event: a\n\n), []},
          {~s(id: 1\ndata: [DONE]\n\n), []}
        ],
        eol <- ["\n", "\r\n", "\r"] do
      text = String.replace(event, "\n", eol)
      assert {text, parse([text])} == {text, expected}
      assert {text, parse(for <<b <- text>>, do: <<b>>)} == {text, expected}
    end
  end

  defp parse(chunks) do
    {events, _} = Enum.flat_map_reduce(chunks, HttpSse.init_stream(), &HttpSse.extract_events/2)
    events
  end
end
