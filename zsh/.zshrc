# Everything a new terminal's zsh loads. Your own bits go in ~/.personalrc and
# ~/.completionrc, so git pull never clashes with them.

# A little hello in every new terminal, but not in each tmux pane, nor in a window too
# small to show it whole: its 95 by 18 block (fastfetch's config), then the prompt's 3
if [[ -z "$TMUX" ]] && (( COLUMNS >= 95 && LINES >= 21 )); then
  command -v fastfetch >/dev/null 2>&1 && fastfetch
fi

# Your own completions in ~/.completionrc, skipped if it doesn't exist
[[ -f ~/.completionrc ]] && source ~/.completionrc

#############
# OH MY ZSH #
#############

export ZSH="$HOME/.oh-my-zsh"

# No theme, Starship draws the prompt
ZSH_THEME=""

plugins=(git zsh-autosuggestions zsh-syntax-highlighting you-should-use zsh-bat)

source $ZSH/oh-my-zsh.sh

#######################
# HYPRPUNK'S OWN BITS #
#######################

source ~/.aliasrc
source ~/.functionrc
source ~/.bindingrc

# The colors of the command you're typing, in the wallpaper's palette (matugen)
highlight_colors="${XDG_STATE_HOME:-$HOME/.local/state}/hyprpunk/zsh-highlight.zsh"
[[ -r "$highlight_colors" ]] && source "$highlight_colors"

#########
# TOOLS #
#########

# fzf, with a preview of files (bat) and folders (eza)
source <(fzf --zsh)
export FZF_CTRL_T_OPTS="--preview 'bat --color=always -n --line-range :500 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always --icons=always {} | head -200'"

# z to jump to the folders you visit most
eval "$(zoxide init zsh)"

##########
# PROMPT #
##########

# Starship, in the wallpaper's palette written by matugen, set up only once even if this
# file is sourced again
export STARSHIP_CONFIG="${XDG_STATE_HOME:-$HOME/.local/state}/hyprpunk/starship.toml"
type starship_zle-keymap-select >/dev/null || \
  {
    eval "$(starship init zsh)"
    # Its own prompts, kept for the transient prompt to bring back: they hand starship
    # the last command's status, duration and jobs, so the arrow turns red on a failure
    _starship_prompt=$PROMPT _starship_rprompt=$RPROMPT
  }

# Transient prompt: once a command is sent, its prompt shrinks to keep the history tidy
autoload -Uz add-zle-hook-widget

# kitty finds your prompt by a mark it slips into it. Swapping the prompt drops that mark,
# and kitty then thinks a command is still running and asks before closing the window
_prompt_mark() {
  (( ${+functions[_ksi_precmd]} )) && PROMPT=$'%{\e]133;A\a%}'$PROMPT
}

_transient_prompt() {
  PROMPT=${_starship_prompt/ prompt / prompt --profile transient }
  RPROMPT=''
  _prompt_mark
  zle reset-prompt
}

_restore_prompt() {
  PROMPT=$_starship_prompt
  RPROMPT=$_starship_rprompt
  _prompt_mark
  zle reset-prompt
}

add-zle-hook-widget zle-line-finish _transient_prompt
add-zle-hook-widget line-init _restore_prompt

# A new palette sends SIGURG to every zsh, so the prompt you're typing at is drawn again
# in its colors, and the command you're typing at your next key. Every other program
# ignores it.
TRAPURG() {
  [[ -r "$highlight_colors" ]] && source "$highlight_colors"
  zle && zle reset-prompt
}

#################
# YOUR OWN BITS #
#################

# Your own tweaks in ~/.personalrc, skipped if it doesn't exist. Read last, so they
# win over anything above, fzf's options and the prompt included.
[[ -f ~/.personalrc ]] && source ~/.personalrc
