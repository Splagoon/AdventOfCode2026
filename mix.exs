defmodule Advent2026.MixProject do
  use Mix.Project

  def project do
    [
      app: :advent2026,
      version: "0.1.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:zee3, "~> 0.6.0"},
      {:priority_queue, "~> 1.1"}
    ]
  end
end
