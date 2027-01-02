defmodule HumanPerceptron.Rooms.State do
  alias HumanPerceptron.Rooms.MessageBuffer

  defstruct id: nil,
            state: :waiting,
            players: %{},
            messages: [],
            bots: %{},
            messages_buffer: MessageBuffer.init(),
            hp: 100,
            # TODO, have a list of topics
            stream_topic: "Reacting to cat videos",
            stream_title: "Waiting...",
            stream_buffer: [],
            available_names: [],
            moderator_id: 0,
            timer: 10

  @personalities [
    "You like to emote a lot. You barely talk. Spamming emotes is your life",
    "You like to correct other users about their statements",
    "You mostly say nice things about the streamer",
    "You point out other users randomly accusing of being bots",
    "You try to do ascii art",
    "You are an equilibrated user. Sometimes just emotes, sometimes responses, sometimes opinions on the stream",
    "You like to crack a bad joke from time to time"
  ]

  @type room() :: %HumanPerceptron.Rooms.State{}

  @spec create_room(room_id :: bitstring(),
          players: %{bitstring() => any()}
        ) :: room()
  def create_room(room_id, players) do
    %HumanPerceptron.Rooms.State{}
    |> Map.put(:id, room_id)
    |> Map.put(:available_names, available_bot_names())
    |> Map.put(:players, players)
    |> generate_bots(10)
  end

  @spec new_message(
          room :: room(),
          player :: bitstring(),
          message :: bitstring()
        ) :: room()

  def new_message(room, player, message) do
    room
    |> Map.update!(:messages_buffer, fn prev ->
      MessageBuffer.add_player_message(prev, player, message)
    end)
  end

  @spec new_messages(
          room :: room(),
          messages :: [%{bitstring() => bitstring()}]
        ) :: room()
  def new_messages(room, messages) do
    room
    |> Map.update!(:messages_buffer, fn prev ->
      MessageBuffer.add_bot_messages(prev, messages)
    end)
  end

  @spec new_stream_title(room :: room(), stream_title: bitstring()) :: room()
  def new_stream_title(room, stream_title) do
    if stream_title do
      room |> Map.put(:stream_title, stream_title)
    else
      room
    end
  end

  @spec new_stream_chunk(
          room :: room(),
          chunk :: bitstring()
        ) :: room()
  def new_stream_chunk(room, chunk) do
    room |> Map.update(:stream_buffer, [], fn prev -> [chunk | prev] end)
  end

  @spec consume_buffer(room :: room()) :: room()
  def consume_buffer(room) do
    case MessageBuffer.consume(room.messages_buffer) do
      {:empty, buffer} ->
        room
        |> Map.put(:messages_buffer, buffer)

      {message, buffer} ->
        room
        |> Map.put(:messages_buffer, buffer)
        |> Map.update!(:messages, fn prev -> [message | prev] end)
    end
  end

  defp generate_bots(room, amount) do
    {bots, remaining_names} = generate_bots([], room.available_names, amount)

    room
    |> Map.put(:bots, bots)
    |> Map.put(:available_names, remaining_names)
  end

  defp generate_bots(bots, usernames, 0) do
    {bots, usernames}
  end

  defp generate_bots(bots, usernames, remaining) do
    {name, usernames} = List.pop_at(usernames, Enum.random(0..length(usernames)))
    bots = [{name, Enum.random(@personalities)} | bots]
    generate_bots(bots, usernames, remaining - 1)
  end

  def join_room(room, real_id) do
    case room.players[real_id] do
      nil ->
        {name, usernames} = extract_random_username(room)

        room
        |> Map.put(:available_names, usernames)
        |> Map.update(:players, %{real_id => %{player_name: name, moderator_turn: 0}}, fn prev ->
          Map.put(prev, real_id, %{player_name: name, moderator_turn: Map.keys(prev) |> length})
        end)

      _player ->
        room
    end
  end

  @spec get_player_role(room :: room(), real_id :: bitstring()) ::
          :moderator | :chatter
  def get_player_role(room, real_id) do
    if room.moderator_id == room.players[real_id].moderator_turn do
      :moderator
    else
      :chatter
    end
  end

  # TODO: This doesn't work when a player leaves the room
  # Some player ids will become unreachable
  @spec rotate_moderator(room :: room()) :: room()
  def rotate_moderator(room) do
    num_players = Map.keys(room) |> length()

    Map.update!(room, :moderator_id, fn prev -> rem(prev + 1, num_players) end)
  end

  def get_player_tag(room, real_id) do
    Map.get(room, :players) |> Map.get(real_id)
  end

  defp extract_random_username(room) do
    List.pop_at(room.available_names, Enum.random(0..length(room.available_names)))
  end

  defp available_bot_names do
    [
      "sHaDoWvOrTeX",
      "aPeXpHaNtOm",
      "FrOsTbItEx",
      "nIgHtCrAwLeR99",
      "vOiDwAlKeR",
      "oBsIdIaNeChO",
      "vEnOmStRiKe",
      "iRoNcLaDgHoSt",
      "VelvetSky22",
      "PixelBloom8",
      "StarlightEcho11",
      "PastelNova07",
      "SilverFern3",
      "DreamWeaver42",
      "ArcticFrost19",
      "tAcTiCaLpOtAtO",
      "wAfFlEnInJa",
      "dUcKwItHaKnIfE",
      "dIsCoLlAmA",
      "pAnIcAtThEdIsCoBaLl",
      "cOuChCoMmAnDeR",
      "tRaShPaNdA",
      "bUrRiToBaNdIt",
      "Zynx99",
      "Nyxie04"
    ]
  end

  @spec start_game(room :: room()) :: room()
  def start_game(room) do
    room |> Map.put(:state, :playing)
  end

  @spec get_players(room :: room()) :: list()
  def get_players(room) do
    players = room.players |> Map.values() |> Enum.map(fn player -> player.player_name end)
    bots = room.bots |> Enum.map(fn {username, _} -> username end)

    Enum.shuffle(players ++ bots)
  end

  @spec take_damage(room :: room()) :: room()
  def take_damage(%{messages_buffer: buffer} = room) do
    {damage, buffer} = MessageBuffer.drain_dmg(buffer)

    room
    |> Map.put(:messages_buffer, buffer)
    |> Map.update!(:hp, fn prev -> max(0, prev - damage) end)
  end

  @spec count_down(room :: room()) :: room()
  def count_down(room) do
    room |> Map.update!(:timer, fn prev -> if prev == 0, do: 10, else: prev - 1 end)
  end

  @spec get_player_messages(room :: room(), player_tag :: bitstring()) :: list()
  def get_player_messages(room, player_tag) do
    room.messages |> Enum.filter(fn {player, _text, _id} -> player == player_tag end)
  end
end
