#!/usr/bin/env bash

WIDTH=40
HEIGHT=18
DELAY=0.12
BEST_FILE="$HOME/.bash_snake_best"

declare -a snake_x
declare -a snake_y

score=0
best=0
length=4
dx=1
dy=0
food_x=0
food_y=0
game_over=0
quit_game=0
OLD_STTY=""

read_best() {
    if [[ -f "$BEST_FILE" ]]; then
        best=$(cat "$BEST_FILE")
        [[ "$best" =~ ^[0-9]+$ ]] || best=0
    else
        best=0
    fi
}

save_best() {
    if (( score > best )); then
        echo "$score" > "$BEST_FILE" 2>/dev/null
        best=$score
    fi
}

setup_terminal() {
    OLD_STTY=$(stty -g)
    stty -echo -icanon time 0 min 0
    tput civis
    clear
}
restore_terminal() {
    tput cnorm
    if [[ -n "$OLD_STTY" ]]; then
        stty "$OLD_STTY"
        OLD_STTY=""
    fi
}

init_game() {
    score=0
    length=4
    dx=1
    dy=0
    game_over=0
    quit_game=0

    snake_x=(20 19 18 17)
    snake_y=(9 9 9 9)

    spawn_food
}

is_snake_cell() {
    local x=$1
    local y=$2

    for ((i=0; i<length; i++)); do
        if (( snake_x[i] == x && snake_y[i] == y )); then
            return 0
        fi
    done

    return 1
}

spawn_food() {
    while true; do
        food_x=$((RANDOM % WIDTH + 1))
        food_y=$((RANDOM % HEIGHT + 1))

        if ! is_snake_cell "$food_x" "$food_y"; then
            break
        fi
    done
}
draw_field() {
    tput cup 0 0

    local screen=""
    local line=""
    local cell=" "
    local x y i

    screen+="BASH SNAKE | Текущий результат: $score | Лучший результат: $best | Управление: WASD / стрелки, Q - выход"$'\n'

    for ((y=0; y<=HEIGHT+1; y++)); do
        line=""

        for ((x=0; x<=WIDTH+1; x++)); do
            if (( y == 0 || y == HEIGHT + 1 || x == 0 || x == WIDTH + 1 )); then
                line+="#"
            elif (( x == food_x && y == food_y )); then
                line+="*"
            elif (( x == snake_x[0] && y == snake_y[0] )); then
                line+="@"
            else
                cell=" "

                for ((i=1; i<length; i++)); do
                    if (( x == snake_x[i] && y == snake_y[i] )); then
                        cell="o"
                        break
                    fi
                done

                line+="$cell"
            fi
        done

        screen+="$line"$'\n'
    done

    printf "%s" "$screen"
}
handle_input() {
    local key=""
    local rest=""

    IFS= read -rsn1 -t 0.001 key

    if [[ -z "$key" ]]; then
        return
    fi

    if [[ "$key" == $'\x1b' ]]; then
        IFS= read -rsn2 -t 0.001 rest

        case "$rest" in
            "[A") key="w" ;;
            "[B") key="s" ;;
            "[C") key="d" ;;
            "[D") key="a" ;;
        esac
    fi

    case "$key" in
        w|W)
            if (( dy != 1 )); then
                dx=0
                dy=-1
            fi
            ;;
        s|S)
            if (( dy != -1 )); then
                dx=0
                dy=1
            fi
            ;;
        a|A)
            if (( dx != 1 )); then
                dx=-1
                dy=0
            fi
            ;;
        d|D)
            if (( dx != -1 )); then
                dx=1
                dy=0
            fi
            ;;
     q|Q)
            quit_game=1
            game_over=1
            ;;
    esac
}

move_snake() {
    local new_x=$((snake_x[0] + dx))
    local new_y=$((snake_y[0] + dy))
    local will_eat=0

    if (( new_x < 1 || new_x > WIDTH || new_y < 1 || new_y > HEIGHT )); then
        game_over=1
        return
    fi

    if (( new_x == food_x && new_y == food_y )); then
        will_eat=1
    fi

    local check_length=$length

    if (( will_eat == 0 )); then
        check_length=$((length - 1))
    fi

    for ((i=0; i<check_length; i++)); do
        if (( snake_x[i] == new_x && snake_y[i] == new_y )); then
            game_over=1
            return
        fi
    done
 for ((i=length; i>0; i--)); do
        snake_x[i]=${snake_x[i-1]}
        snake_y[i]=${snake_y[i-1]}
    done

    snake_x[0]=$new_x
    snake_y[0]=$new_y

    if (( will_eat == 1 )); then
        ((length++))
        ((score += 10))
        spawn_food
    else
        unset snake_x[length]
        unset snake_y[length]
    fi
}

play_game() {
    read_best
    init_game
    setup_terminal

    while (( game_over == 0 )); do
        draw_field
        handle_input
        move_snake
        sleep "$DELAY"
    done

    restore_terminal
    clear

    save_best

    if (( quit_game == 1 )); then
        echo "Игра завершена пользователем."
    else
	    echo "Игра окончена.(-_-)"
    fi

    echo "Очки: $score"
    echo "Лучший результат: $best"
    echo
    read -p "Нажмите Enter для возврата в меню..."
}

show_rules() {
    clear
    echo "BASH SNAKE"
    echo
    echo "Цель игры:"
    echo "Управлять змейкой, собирать еду и набирать очки."
    echo
    echo "Обозначения:"
    echo "@ - голова змейки"
    echo "o - тело змейки"
    echo "* - еда"
    echo "# - стена"
    echo
    echo "Управление:"
    echo "W / стрелка вверх    - вверх"
    echo "S / стрелка вниз     - вниз"
    echo "A / стрелка влево    - влево"
    echo "D / стрелка вправо   - вправо"
    echo "Q                   - выход из игры"
    echo
    read -p "Нажмите Enter для возврата в меню..."
}
main_menu() {
    while true; do
        clear
        echo "BASH SNAKE"
        echo "1. Начать игру"
        echo "2. Правила"
        echo "3. Выход"
        echo

        read -p "Выберите пункт: " choice

        case "$choice" in
            1)
                play_game
                ;;
            2)
                show_rules
                ;;
            3)
                clear
                echo "Выход."
                exit 0
                ;;
            *)
                echo "Ошибка: неверный пункт меню."
                sleep 1
                ;;
        esac
    done
}

trap 'restore_terminal; exit' INT TERM
trap 'restore_terminal' EXIT

main_menu


