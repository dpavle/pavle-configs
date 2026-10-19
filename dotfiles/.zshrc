########################################################################################################################
############################################ Standard ZSH/OMZ configuration ############################################
########################################################################################################################

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load
ZSH_THEME="bira"

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
zstyle ':omz:update' mode reminder  # just remind me to update when it's time

#RPROMPT='$(azure_prompt_info)'

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
HIST_STAMPS="mm/dd/yyyy"

# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
plugins=(git azure zsh-autosuggestions git-auto-status fzf zsh-vi-mode)

# Keep in mind that plugins need to be added before oh-my-zsh.sh is sourced.
source $ZSH/oh-my-zsh.sh

############################################################################################################
############################################ User configuration ############################################
############################################################################################################

function zvm_after_init() {

  # Enable 'fzf' integration
  source <(fzf --zsh)

  # Attach to existing 'default' TMUX session or spawn a new one if it doesn't exist
  if command -v tmux &> /dev/null && [ -z "$TMUX" ] && [ -z "$SSH_CONNECTION" ]; then
    tmux attach-session -t default || tmux new-session -s default
  fi

  # Enable 'zoxide' integration
  eval "$(zoxide init zsh)"

  # Start 'ssh-agent'
  eval $(ssh-agent) > /dev/null
}

################################################################################################################
############################################ User-defined functions ############################################
################################################################################################################

# Generate a random string of 'n' length
function genstr() {
  head /dev/urandom | tr -dc A-Za-z0-9 | head -c $1
  echo ''
}

# Override the default ssh command to dynamically rename the Tmux window
ssh() {
  if [ -n "$TMUX" ]; then
    # Loop through arguments to find the target host (first non-flag argument)
    for arg in "$@"; do
      if [[ "$arg" != -* ]]; then
        if [[ "$arg" == *@* ]]; then
          host="${arg#*@}"  # extract host from user@host
        else
          host="$arg"
        fi
        break
      fi
    done
    # Save the local hostname to restore later
    original_window_name="$(tmux display-message -p -F '#{window_name}')"

    # Strip any trailing junk or whitespace
    host="$(echo "$host" | cut -d' ' -f1)"

    # Rename the Tmux window to the SSH target
    [ -n "$host" ] && tmux rename-window "$host"

    # Run the actual SSH command
    command ssh "$@"

    # Restore the original window name after logout
    tmux rename-window "$original_window_name"
  else
    # Not in Tmux — just run ssh normally
    command ssh "$@"
  fi
}

######################################################################################################
############################################ User aliases ############################################
######################################################################################################

# shortcuts
alias fm="ranger"
alias usage="du -h --max-depth 1"
alias ls="ls -l --color=auto"
alias tl="task list"
alias tpl="bugwarrior pull && task list"
if [[ $(systemd-detect-virt) == 'wsl' ]]; then
  alias getclip="powershell.exe /c Get-Clipboard"
else
  function getclip() {
    echo "not supported." >&2
  }
fi
function wituc() { # wit url copy
  if [[ -z "$1" ]]; then
    clip=$(getclip)
    if echo "$clip" | grep -qP "(?i)task_? ?[0-9]+"; then
      wit url "$(echo "$clip" | grep -Po "(?i)task_? ?[0-9]+" | grep -Eo "[0-9]+")" | tr -d '\n' | tee >(clip.exe)
    fi
  else
    wit url "$1" | tee /dev/tty | tr -d '\n' | clip.exe
  fi
}

function view-ssl-cert {
  if [[ "$1" == "" ]]; then
    echo "No certificate file specified."
    return
  elif [[ ! -f "$1" ]]; then
    echo "'$1' is not a file."
    return
  fi

  openssl x509 -in "$1" -text -noout
}

# git shortcuts
alias gits="git status"
alias gitcm="git commit -m"
alias gitcam="git commit -am"
alias gitp="git push"

alias cd="z" # replace 'cd' with 'zoxide'
alias vim="nvim" # replace regular vim with neovim

######################################################################################################
############################################ PATH changes ############################################
######################################################################################################

path+=("$HOME/.local/bin")

# /opt/*-tools
path+=('/opt/ondemand-tools' '/opt/ssh-tools' '/opt/azdo-tools')

# Golang
path+=('/usr/local/go/bin')
GOPATH="$HOME/go/bin"
path+=("$GOPATH") # path for go packages

# Vagrant
export VAGRANT_WSL_ENABLE_WINDOWS_ACCESS="1"
path+=('/mnt/c/Program Files/Oracle/VirtualBox')

# lua-language-server
path+=('/opt/luals/bin')

# YARN - JavaScript package manager
path+=("${HOME}/.yarn/bin")

# Python (pip) user packages
path+=("${HOME}/.local/bin")

# Brew
path+=("/home/linuxbrew/.linuxbrew/bin")

# NVM - Node Version Manager
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm

# Rust
if [[ -f "$HOME/.cargo/env" ]]; then
  . "$HOME/.cargo/env"
fi

# .NET
if [[ -d "$HOME/.dotnet" ]]; then
  DOTNET_ROOT="$HOME/.dotnet"
  path+=("$DOTNET_ROOT" "$DOTNET_ROOT/tools")
fi

export PATH

#######################################################################################################
############################################ Miscellaneous ############################################
#######################################################################################################

# Run 'ls' after every 'cd'
function list_all() {
  emulate -L zsh
  ls
}
if [[ ${chpwd_functions[(r)list_all]} != "list_all" ]];then
  chpwd_functions=(${chpwd_functions[@]} "list_all")
fi

# https://www.reddit.com/r/linux_gaming/comments/1jh2sdr/i_automated_switching_to_steam_gamemode_and_back/
alias gsteam="gamescope-session; chvt 2; exit"

# WSL <-> Windows browser integration
if [[ $(systemd-detect-virt) == 'wsl' ]]; then
  BROWSER=/opt/firefox
  export BROWSER
fi

if [[ $(tty) == "/dev/tty3" ]]; then
  gsteam
fi

# https://taskwarrior.org/
[[ -n $(which task 2>/dev/null) ]] && task list

# azcopy setup
export AZCOPY_AUTO_LOGIN_TYPE=AZCLI
AZCOPY_TENANT_ID=$(az account show --query 'tenantId' | tr -d '"' || true)
export AZCOPY_TENANT_ID

# Use truecolor in supported terminals
export COLORTERM=truecolor

ACME_SH_ENV_FILE="${HOME}/.acme.sh/acme.sh.env"
[[ -f "${ACME_SH_ENV_FILE}" ]] && source "${ACME_SH_ENV_FILE}"

# Completions
[[ -n $(which kubectl 2>/dev/null) ]] && source <(kubectl completion zsh)
