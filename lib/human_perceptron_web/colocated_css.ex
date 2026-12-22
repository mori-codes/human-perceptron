defmodule HumanPerceptronWeb.ColocatedCSS do
  use Phoenix.LiveView.ColocatedCSS

  @impl true
  def transform("style", _attrs, css, meta) do
    IO.inspect(
      {meta.file, meta.line, css},
      label: "COLOCATED CSS TRANSFORM"
    )

    {:ok, css, []}
  end
end
