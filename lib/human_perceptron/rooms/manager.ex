# I think I need to detect when a room crashes and
# instead of making this crash
# do a cleanup of the room id item

defmodule HumanPerceptron.Rooms.Manager do
  use GenServer
  alias HumanPerceptron.Rooms.{Bots, RoomPresence}

  def start_link(_) do
    IO.puts("Room Manager Online")
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  @spec get_room(id :: bitstring(), connected :: boolean()) :: pid() | :not_found
  def get_room(id, connected) do
    GenServer.call(__MODULE__, {:get_room, id, connected})
  end

  @spec create_room(id :: bitstring(), players :: %{bitstring() => any()}) :: pid()
  def create_room(id, players) do
    GenServer.call(__MODULE__, {:create_room, id, players})
  end

  @spec delete_room(id :: bitstring()) :: :ok
  def delete_room(id) do
    GenServer.cast(__MODULE__, {:delete_room, id})
  end

  @impl true
  def init(_init_arg) do
    {:ok, %{}}
  end

  @impl true
  def handle_call({:get_room, id, connected}, {pid, _tag}, state) do
    IO.puts("Joining game")

    {room, presence} = Map.get(state, id, {:not_found, :not_found})

    case room do
      :not_found ->
        {:reply, :not_found, state}

      _ ->
        connected and RoomPresence.player_joined(presence, pid)
        {:reply, room, state}
    end
  end

  @impl true
  def handle_call({:create_room, id, players}, _from, state) do
    IO.puts("Creating room #{id}")
    {:ok, room} = Bots.start_link({id, players})
    {:ok, presence} = RoomPresence.start_link({id})

    {:reply, room, Map.put(state, id, {room, presence})}
  end

  @impl true
  def handle_cast({:delete_room, id}, state) do
    IO.puts("TODO: Deleting #{id} for good")
    {room, _presence} = Map.get(state, id)
    Bots.close_room(room)

    {:noreply, state |> Map.delete(id)}
  end
end
