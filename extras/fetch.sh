fetch() {
    local k rest st
    local -a args=("$@")
    printf '\e[?1049h\e[H\e[2J'
    fastfetch "${args[@]}"
    trap 'printf "\e[H\e[2J"; fastfetch "${args[@]}"' WINCH
    while true; do
        IFS= read -rsn1 -t 0.25 k
        st=$?
        if [ "$st" -gt 128 ]; then
            continue
        fi
        case "$k" in
            q|Q|e|E|x|X|" "|"")
                break
                ;;
            $'\e')
                IFS= read -rsn5 -t 0.02 rest
                [ -z "$rest" ] && break
                ;;
        esac
    done
    trap - WINCH
    printf '\e[?1049l\e[1A\e[2K\e[1A\e[2K'
}
