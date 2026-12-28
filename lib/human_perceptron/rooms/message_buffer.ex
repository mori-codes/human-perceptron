defmodule HumanPerceptron.Rooms.MessageBuffer do
  defstruct bot_messages: [],
            human_messages: :queue.new(),
            message_id_counter: 0,
            accumulated_dmg: 0

  @type buffer() :: %HumanPerceptron.Rooms.MessageBuffer{}

  def init() do
    %HumanPerceptron.Rooms.MessageBuffer{}
  end

  def consume(%{bot_messages: [], human_messages: {[], []}} = buffer) do
    IO.puts("Consuming from buffer:(")

    {:empty, buffer}
  end

  def consume(%{bot_messages: [], human_messages: human_messages} = buffer) do
    IO.puts("Consuming from buffer:I")

    {{:value, next_message}, rest} = :queue.out(human_messages)

    {next_message, buffer |> Map.put(:human_messages, rest)}
  end

  def consume(%{bot_messages: bot_messages, human_messages: {[], []}} = buffer) do
    [next_message | rest] = bot_messages

    {next_message, buffer |> Map.put(:bot_messages, rest)}
  end

  def consume(%{bot_messages: bot_messages, human_messages: human_messages} = buffer) do
    pick = :rand.uniform()
    IO.puts("Consuming from buffer: #{pick}")

    if pick <= 0.25 do
      {{:value, next_message}, rest} = :queue.out(human_messages)

      {next_message, buffer |> Map.put(:human_messages, rest)}
    else
      [next_message | rest] = bot_messages

      {next_message, buffer |> Map.put(:bot_messages, rest)}
    end
  end

  def add_bot_messages(
        %{bot_messages: bot_messages, message_id_counter: id_counter} = buffer,
        messages
      ) do
    messages =
      messages
      |> Stream.with_index()
      |> Enum.map(fn {message, index} ->
        {message["user"], message["message"], index + id_counter}
      end)

    buffer
    |> Map.put(:bot_messages, bot_messages ++ messages)
    |> Map.put(:message_id_counter, id_counter + length(messages))
  end

  @spec add_player_message(
          buffer :: buffer(),
          player :: bitstring(),
          message :: bitstring()
        ) :: buffer()
  def add_player_message(buffer, player, message) do
    buffer
    |> Map.update!(:human_messages, fn prev -> :queue.in({player, message, buffer.message_id_counter}, prev) end)
    |> Map.update!(:message_id_counter, fn prev -> prev + 1 end)
    |> Map.update!(:accumulated_dmg, fn prev -> prev + calculate_player_dmg(message) end)
  end

  # Min 3, max 20
  # Split by spaces, each word with more than 4 characters extra point
  defp calculate_player_dmg(message) do
    String.split(message, " ")
    |> Enum.filter(fn elem -> String.length(elem) > 3 end)
    |> length
    |> max(3)
    |> min(20)
  end

  @spec drain_dmg(buffer :: buffer()) :: {integer(), buffer()}
  def drain_dmg(buffer) do
    {buffer.accumulated_dmg, buffer |> Map.put(:accumulated_dmg, 0)}
  end
end
