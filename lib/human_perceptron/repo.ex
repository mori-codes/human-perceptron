defmodule HumanPerceptron.Repo do
  use Ecto.Repo,
    otp_app: :human_perceptron,
    adapter: Ecto.Adapters.Postgres
end
