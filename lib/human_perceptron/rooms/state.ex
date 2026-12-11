defmodule HumanPerceptron.Rooms.State do
  defstruct id: nil,
            state: :waiting,
            players: %{},
            messages: [],
            bots: %{},
            messages_buffer: [],
            hp: 100,
            # TODO, have a list of topics
            stream_topic: "Reacting to cat videos",
            available_names: []

  @personalities [
    "You like to emote a lot. You barely talk. Spamming emotes is your life",
    "You like to correct other users about their statements",
    "You mostly say nice things about the streamer",
    "You point out other users randomly accusing of being bots",
    "You try to do ascii art",
    "You are an equilibrated user. Sometimes just emotes, sometimes responses, sometimes opinions on the stream",
    "You like to crack a bad joke from time to time"
  ]

  @spec create_room(room_id :: bitstring(),
          players: %{bitstring() => any()}
        ) :: %HumanPerceptron.Rooms.State{}
  def create_room(room_id, players) do
    %HumanPerceptron.Rooms.State{}
    |> Map.put(:id, room_id)
    |> Map.put(:available_names, available_bot_names())
    |> Map.put(:players, players)
    |> generate_bots(10)
  end

  @spec new_message(
          room :: %HumanPerceptron.Rooms.State{},
          player :: bitstring(),
          message :: bitstring()
        ) :: %HumanPerceptron.Rooms.State{}

  def new_message(room, player, message) do
    room
    |> Map.update(:messages_buffer, [{player, message}], fn prev -> [{player, message} | prev] end)
  end

  @spec new_messages(
          room :: %HumanPerceptron.Rooms.State{},
          messages :: []
        ) :: %HumanPerceptron.Rooms.State{}
  def new_messages(room, []) do
    room
  end

  @spec new_messages(
          room :: %HumanPerceptron.Rooms.State{},
          messages :: [%{bitstring() => bitstring()}]
        ) :: %HumanPerceptron.Rooms.State{}
  def new_messages(room, messages) do
    messages = Enum.map(messages, fn message -> {message["user"], message["message"]} end)

    room |> Map.update(:messages_buffer, messages, fn prev -> Enum.concat(prev, messages) end)
  end

  @spec consume_buffer(room :: %HumanPerceptron.Rooms.State{}) :: %HumanPerceptron.Rooms.State{}
  def consume_buffer(%{messages_buffer: []} = room) do
    room
  end

  @spec consume_buffer(room :: %HumanPerceptron.Rooms.State{}) :: %HumanPerceptron.Rooms.State{}
  def consume_buffer(room) do
    [message | rest] = room.messages_buffer

    room
    |> Map.update(:messages, [message], fn prev -> [message | prev] end)
    |> Map.put(:messages_buffer, rest)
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

  # TODO: Check if real_id is already inside
  def join_room(room, real_id) do
    case room.players[real_id] do
      nil ->
        {name, usernames} = extract_random_username(room)

        room
        |> Map.put(:available_names, usernames)
        |> Map.update(:players, %{real_id => %{player_name: name}}, fn prev ->
          Map.put(prev, real_id, %{player_name: name})
        end)

      _player ->
        room
    end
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

  @spec start_game(room :: %HumanPerceptron.Rooms.State{}) :: %HumanPerceptron.Rooms.State{}
  def start_game(room) do
    room |> Map.put(:state, :playing)
  end

  @spec get_players(room :: %HumanPerceptron.Rooms.State{}) :: list()
  def get_players(room) do
    players = room.players |> Map.values() |> Enum.map(fn player -> player.player_name end)
    bots = room.bots |> Enum.map(fn ({username, _}) -> username end)

    Enum.shuffle(players ++ bots)
  end
end
