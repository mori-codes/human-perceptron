defmodule HumanPerceptron.Rooms.Bots do
  use GenServer
  alias HumanPerceptron.Rooms.{State, Generator}

  @spec start_link({room_id :: bitstring(), players :: %{bitstring() => any()}}) :: tuple()
  def start_link({room_id, players}) do
    GenServer.start_link(__MODULE__, {room_id, players}, [])
  end

  def get_room(server) do
    GenServer.call(server, :get_state)
  end

  def generate_interactions(server) do
    GenServer.cast(server, :generate)
  end

  def join_room(server, user_id) do
    GenServer.cast(server, {:join, user_id})
  end

  def get_player_from_user_id(server, user_id) do
    GenServer.call(server, {:get_player, user_id})
  end

  def get_player_role(server, user_id) do
    GenServer.call(server, {:get_player_role, user_id})
  end

  def get_player_messages(server, tag) do
    GenServer.call(server, {:get_player_messages, tag})
  end

  def submit_message(server, user_id, message) do
    GenServer.cast(server, {:submit_message, user_id, message})
  end

  def start_game(server) do
    GenServer.cast(server, :start_game)
  end

  def get_players(server) do
    GenServer.call(server, :get_players)
  end

  def close_room(server) do
    GenServer.cast(server, :close_game)
  end

  @impl true
  def init({room_id, players}) do
    {:ok, State.create_room(room_id, players)}
  end

  @impl true
  def handle_continue(:updates, state) do
    Phoenix.PubSub.broadcast(HumanPerceptron.PubSub, "room-update-#{state.id}", :new)

    {:noreply, state}
  end

  @impl true
  def handle_continue(:take_damage, state) do
    state = State.take_damage(state)

    {:noreply, state, {:continue, :updates}}
  end

  @impl true
  def handle_continue(:start_consuming_buffer, state) do
    send(self(), :extract_bot_message)
    Process.send_after(self(), :count_down, 1000)

    {:noreply, state}
  end

  @impl true
  def handle_info({:new_batch, data}, state) do
    state =
      state
      |> State.new_stream_title(data["stream_title"])
      |> State.new_messages(data["messages"])
      |> State.new_stream_chunk(data["stream"])

    {:noreply, state, {:continue, :start_consuming_buffer}}
  end

  @impl true
  def handle_info(:extract_bot_message, %{hp: 0} = state) do
    {:noreply, state}
  end

  @impl true
  def handle_info(:extract_bot_message, state) do
    state = State.consume_buffer(state)
    Process.send_after(self(), :extract_bot_message, Enum.random(1000..2500))

    {:noreply, state, {:continue, :updates}}
  end

  @impl true
  def handle_info(:count_down, state) do
    state = State.count_down(state)
    Process.send_after(self(), :count_down, 1000)
    Phoenix.PubSub.broadcast(HumanPerceptron.PubSub, "room-update-#{state.id}", {:timer, state.timer})


    if state.timer == 0, do: {:noreply, state, {:continue, :take_damage}}, else: {:noreply, state}
  end

  @impl true
  def handle_cast({:new_message, player, message}, state) do
    {:noreply, state |> State.new_message(player, message), {:continue, :updates}}
  end

  @impl true
  def handle_cast(:generate, state) do
    Generator.generate_interactions(state)
    {:noreply, state}
  end

  @impl true
  def handle_cast({:join, user_id}, state) do
    {:noreply, State.join_room(state, user_id), {:continue, :updates}}
  end

  @impl true
  def handle_cast({:submit_message, player_tag, message}, state) do
    {:noreply, State.new_message(state, player_tag, message)}
  end

  @impl true
  def handle_cast(:start_game, state) do
    {:noreply, State.start_game(state), {:continue, :updates}}
  end

  # TODO: It should also cancel running requests
  @impl true
  def handle_cast(:close_game, state) do
    {:stop, :normal, state}
  end

  @impl true
  def handle_call(:get_state, _from, state) do
    {:reply, state, state}
  end

  @impl true
  def handle_call({:get_player, real_id}, _from, state) do
    {:reply, State.get_player_tag(state, real_id), state}
  end

  @impl true
  def handle_call({:get_player_role, real_id}, _from, state) do
    {:reply, State.get_player_role(state, real_id), state}
  end

  @impl true
  def handle_call(:get_players, _from, state) do
    {:reply, State.get_players(state), state}
  end

  @impl true
  def handle_call({:get_player_messages, tag}, _from, state) do
    {:reply, State.get_player_messages(state, tag), state}
  end
end
