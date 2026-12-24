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

  defp parse(chunks) do
    {events, _} = Enum.flat_map_reduce(chunks, HttpSse.init_stream(), &HttpSse.extract_events/2)
    events
  end
end
