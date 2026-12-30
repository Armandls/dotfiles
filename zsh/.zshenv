# ~/.zshenv — zsh lo lee SIEMPRE (login, interactivo y scripts).
# Solo entorno; nada que imprima o necesite terminal.

typeset -U path PATH   # sin entradas duplicadas
path=("$HOME/.local/bin" $path)
