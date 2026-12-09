vmname := "brcvm"
big_measurements   := "measurements.txt"
medium_measurements := "measurements_100000000.txt"
small_measurements  := "measurements_10000000.txt"


create_vm:
  #!/bin/bash
  PWD=$(pwd)
  limactl start --param brcdir=$PWD --name {{vmname}} 1-brc-vm.yaml -y

shell:
  limactl shell {{vmname}}

stop_vm:
  limactl stop {{vmname}} --force

remove_vm:
  limactl remove {{vmname}} --force

destroy_vm: stop_vm remove_vm

p_run_brc_s:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{small_measurements}} uv run python-solution/main.py

p_run_brc_gpt_s:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{small_measurements}} uv run python-solution/gpt-sol.py

g_run_brc_s:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{small_measurements}} go run go-solution/main.go

g_run_brc_m:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{medium_measurements}} go run go-solution/main.go

g_run_brc_b:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{big_measurements}} go run go-solution/main.go

gc_run_brc_s:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{small_measurements}} go run go-solution-claude/main.go

gc_run_brc_m:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{medium_measurements}} go run go-solution-claude/main.go

gc_run_brc_b:
  #!/bin/bash
  MEASUREMENTS_FILE=$PWD/challenge/data/{{big_measurements}} go run go-solution-claude/main.go

duckdb_query := "
.timer on
SELECT city,
       MIN(temp) AS min_temp,
       MAX(temp) AS max_temp,
       AVG(temp)::DECIMAL(4,1) AS avg_temp
FROM read_csv('DATA_DIR/FILE',
    delim = ';',
    header = false,
    auto_detect = false,
    columns = {'city': 'VARCHAR', 'temp': 'DECIMAL(3,1)'})
GROUP BY city
ORDER BY city;
"

# interactive shell in docker (slow on macOS: VM file sharing + limited CPUs)
run_duckdb:
  #!/bin/bash
  docker run --rm --name duckdb -it \
  --volume=./challenge/data:/mnt/data \
  duckdb/duckdb:2.0.1

# run the query in docker: just d_run_brc measurements_10000000.txt
d_run_brc file=small_measurements:
  #!/bin/bash
  QUERY=$(echo "{{duckdb_query}}" | sed "s|DATA_DIR|/mnt/data|; s|FILE|{{file}}|")
  echo "$QUERY" | docker run --rm -i \
  --volume=./challenge/data:/mnt/data \
  duckdb/duckdb:2.0.1

# run the query natively (brew install duckdb): just n_run_brc measurements.txt
n_run_brc file=small_measurements:
  #!/bin/bash
  QUERY=$(echo "{{duckdb_query}}" | sed "s|DATA_DIR|$PWD/challenge/data|; s|FILE|{{file}}|")
  echo "$QUERY" | duckdb
