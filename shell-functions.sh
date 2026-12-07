subdir-do() {
    local parallel=0
    local max_jobs=0

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -p|--parallel) parallel=1; shift ;;
            -j|--jobs) max_jobs=$2; shift 2 ;;
            *) break ;;
        esac
    done

    echo "=== ${@} ==="
    local pids=()

    for d in */; do
        if [[ $parallel -eq 1 ]]; then
            if [[ $max_jobs -gt 0 ]]; then
                while [[ $(jobs -rp | wc -l) -ge $max_jobs ]]; do
                    wait -n 2>/dev/null || sleep 0.1
                done
            fi
            (
                echo ">>> entering $d"
                cd "$d" && bash --norc --noprofile -O expand_aliases -c "$(alias); ${*}"
                echo "<<< exiting $d"
            ) &
            pids+=($!)
        else
            (
                cd "$d"
                echo ">>> entering $d"
                bash --norc --noprofile -O expand_aliases -c "$(alias); ${*}"
                echo "<<< exiting $d"
            )
        fi
    done

    [[ $parallel -eq 1 ]] && wait "${pids[@]}"
}

timeit.sh() {
    temp_file=$(mktemp)

    timeit.sh-summary() {
        < $temp_file sort -h | awk '
            function pstat(c,v,p) {
              i = int((c-1) * p / 100.0)
              return v[i]
            }

            {
              values[count++]=$1
              sum += $1
              sumsq += $1*$1
            }

            END {
              print "sum: " sum \
                  ", mean: " sum/NR \
                  ", stdev: " sqrt(sumsq/NR - (sum/NR)*(sum/NR)) \
                  ", p0: " pstat(count, values, 0) \
                  ", p50: " pstat(count, values, 50) \
                  ", p90:" pstat(count, values, 90) \
                  ", p99: " pstat(count, values, 99) \
                  ", p100: " pstat(count, values, 100)
            }
        ' >> /dev/stderr
        echo "total: " $(( $tot_stop - $tot_start )) >> /dev/stderr
        rm -f $temp_file
    }

    trap "echo 'User requested exit' ; timeit.sh-summary ; return" SIGINT SIGTERM

    SAMPLE_COUNT=10000

    if [[ $(echo "$1" | grep -P '^[0-9]+$') == "$1" ]]
    then
      echo "Sample count is being set $1"
      SAMPLE_COUNT=$1
      shift
    fi

    the_cmd="$@"

    echo "Will repeat ${SAMPLE_COUNT} times: ${@}"

    repeater() {
      for (( i=0; i<$SAMPLE_COUNT; i++ ))
      do
        echo $i
        start_time=$(date +%s.%N)
        eval $the_cmd
        stop_time=$(date +%s.%N)
        echo $(( $stop_time - $start_time )) >> $temp_file
      done
    }

    tot_start=$(date +%s.%N)
    repeater
    tot_stop=$(date +%s.%N)

    timeit.sh-summary
}

dark() {
    echo "return { color_scheme = 'Builtin Dark' }" > ~/.config/wezterm/color_scheme.lua
    echo "vim.opt.background='dark'" > ~/.config/nvim/background.lua
    gsettings set org.gnome.desktop.interface gtk-theme Yaru-magenta-dark
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark
}
alias night=dark

light() {
    echo "return { color_scheme = 'Builtin Light' }" > ~/.config/wezterm/color_scheme.lua
    echo "vim.opt.background='light'" > ~/.config/nvim/background.lua
    gsettings set org.gnome.desktop.interface gtk-theme Yaru-magenta
    gsettings set org.gnome.desktop.interface color-scheme prefer-light
}
alias day=light
