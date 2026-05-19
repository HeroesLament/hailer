.PHONY: deps compile setup run test format clean

deps:
	mix deps.get

compile: deps
	mix compile

setup: deps
	mix ecto.setup

run: compile
	iex -S mix

test:
	mix test

format:
	mix format

clean:
	mix deps.clean --all
	rm -rf _build deps mix.lock *.db *.db-shm *.db-wal
