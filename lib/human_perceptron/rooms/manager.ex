defmodule HumanPerceptron.Rooms.Manager do
  use GenServer
  alias HumanPerceptron.Rooms.Bots

  def start_link(_) do
    IO.puts("Room Manager Online")
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  @spec get_room(id::bitstring()) :: pid()
  def get_room(id) do
    GenServer.call(__MODULE__, {:get_room, id})
  end

  @spec create_room(id:: bitstring(), players :: %{bitstring() => any()}) :: pid()
  def create_room(id, players) do
    GenServer.call(__MODULE__, {:create_room, id, players})
  end

  @impl true
  def init(_init_arg) do
    {:ok, %{}}
  end

  @impl true
  def handle_call({:get_room, id}, _from, state) do
    {:reply, Map.get(state, id), state}
  end

  @impl true
  def handle_call({:create_room, id, players}, _from, state) do
    {:ok, room} = Bots.start_link({id, players})

    {:reply, room, Map.put(state, id, room)}
  end
end
