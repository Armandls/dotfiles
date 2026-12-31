# ~/.zshrc — migrado de ~/.bashrc

# ---- Secretos (fuera del repo, permisos 600) --------------------------------
[[ -r ~/.config/zsh/secrets.zsh ]] && source ~/.config/zsh/secrets.zsh

# ---- Historial --------------------------------------------------------------
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
HISTSIZE=50000
SAVEHIST=50000
[[ -d ${HISTFILE:h} ]] || mkdir -p "${HISTFILE:h}"
setopt SHARE_HISTORY          # compartido entre terminales abiertas
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS HIST_VERIFY

# ---- Opciones ---------------------------------------------------------------
setopt AUTO_CD INTERACTIVE_COMMENTS NO_BEEP

# ---- Autocompletado ---------------------------------------------------------
autoload -Uz compinit
() {
    setopt local_options extended_glob
    local dump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
    mkdir -p "${dump:h}"
    # Regenera el caché una vez al día; el resto de arranques lo reutilizan.
    if [[ -f $dump && -z $dump(#qN.mh+24) ]]; then
        compinit -C -d "$dump"
    else
        compinit -d "$dump"
    fi
}
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{8}-- %d --%f'
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compcache"

# ---- Teclas (modo emacs, como bash) -----------------------------------------
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search   '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line '^[OH' beginning-of-line '^[[1~' beginning-of-line
bindkey '^[[F' end-of-line       '^[OF' end-of-line       '^[[4~' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word '^[[1;5D' backward-word

# ---- Alias ------------------------------------------------------------------
alias ls='eza --icons=auto --group-directories-first -F'
alias ll='eza -l --icons=auto --group-directories-first --git --header -F'
alias la='eza -la --icons=auto --group-directories-first --git --header -F'
alias lt='eza --tree --level=2 --icons=auto -F'
alias usage='du -had 1'
alias grep='grep --color=auto'
alias up-full='sudo wg-quick up casa-full'
alias down-full='sudo wg-quick down casa-full'
alias up-split='sudo wg-quick up casa-split'
alias down-split='sudo wg-quick down casa-split'

# ---- Prompt -----------------------------------------------------------------
# Dos líneas:
#   armand@archlinux ~/Descargas  took 2s
#   ❯ <comando>
# La flecha es verde si el último comando fue bien y roja si falló. El prompt
# se queda en pantalla al pulsar Enter. Sin git. Los colores salen del tema
# activo (~/.config/zsh/theme.zsh, lo genera `theme`).
zmodload zsh/datetime

# Valores por defecto (Nord) por si theme.zsh aún no existe
: ${THEME_OK:=#a3be8c} ${THEME_ERR:=#bf616a} ${THEME_NAME:=#88c0d0}
: ${THEME_DIR:=#81a1c1} ${THEME_DUR:=#7b88a1}

typeset -g _cmd_start= _prompt_c= _prompt_dur= _prompt_seen=

_prompt_preexec() { _cmd_start=$EPOCHREALTIME }

# $1 = segundos (float) -> $REPLY: 850ms · 1.2s · 2m 5s · 1h 3m
_prompt_fmt_duration() {
    local -F s=$1
    local -i t=$(( s )) ms=$(( s * 1000 ))   # asignar a entero trunca
    if   (( s < 1 ));    then REPLY="${ms}ms"
    elif (( s < 60 ));   then printf -v REPLY '%.1fs' $s
    elif (( t < 3600 )); then REPLY="$(( t / 60 ))m $(( t % 60 ))s"
    else                      REPLY="$(( t / 3600 ))h $(( t % 3600 / 60 ))m"
    fi
}

_prompt_precmd() {
    local last=$?                      # debe ser lo primero: código de salida
    _theme_reload

    # La duración solo cambia si se ejecutó un comando (un Enter vacío la conserva)
    if [[ -n $_cmd_start ]]; then
        _prompt_fmt_duration $(( EPOCHREALTIME - _cmd_start ))
        _prompt_dur=$REPLY
        _cmd_start=
    fi

    # Línea en blanco entre comandos, pero no antes del primer prompt
    [[ -n $_prompt_seen ]] && print
    _prompt_seen=1

    _prompt_c=$THEME_OK
    (( last )) && _prompt_c=$THEME_ERR

    PROMPT="%F{$THEME_NAME}%B%n@%m%b%f %F{$THEME_DIR}%~%f"
    [[ -n $_prompt_dur ]] && PROMPT+="  %F{$THEME_DUR}took ${_prompt_dur}%f"
    PROMPT+=$'\n'"%F{$_prompt_c}❯%f "
}

preexec_functions+=(_prompt_preexec)
precmd_functions+=(_prompt_precmd)

# ---- Colores de plugins según el tema activo --------------------------------
# `theme` regenera ~/.config/zsh/theme.zsh; se vuelve a leer en el siguiente
# prompt si cambió, así las terminales abiertas siguen el tema sin reiniciar.
zmodload -F zsh/stat b:zstat 2>/dev/null
typeset -g _theme_mtime=0
_theme_reload() {
    local f=~/.config/zsh/theme.zsh; local -a st
    [[ -r $f ]] || return
    zstat -A st +mtime -- "$f" 2>/dev/null || return
    if [[ $st[1] != $_theme_mtime ]]; then
        _theme_mtime=$st[1]
        source "$f"
    fi
}
# (_prompt_precmd lo invoca antes de dibujar cada prompt)

# ---- Plugins (pacman -S zsh-autosuggestions zsh-syntax-highlighting) --------
[[ -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] \
    && source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
# syntax-highlighting debe cargarse el último
[[ -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] \
    && source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ---- Resumen del sistema al abrir una terminal ------------------------------
(( $+commands[fastfetch] )) && fastfetch
