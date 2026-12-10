__:

{
    programs.tmux = {
        enable = true;
        mouse = true;
        keyMode = "vi";

        extraConfig = ''
            # --- 1. Open new windows and panes in the current directory ---
            bind c new-window -c "#{pane_current_path}"
            bind '"' split-window -v -c "#{pane_current_path}"
            bind % split-window -h -c "#{pane_current_path}"

            set-option -g status-style bg=white,fg=black

            # Hide the status bar by default
            set -g status off
            # Toggle status bar visibility with Prefix + b
            bind-key b set-option -g status
            #Toggle tmux window resize
            bind -n F10 set -g window-size latest \; display-message "Resize: Auto"
            bind -n F11 set -g window-size manual \; display-message "Resize: Manual"

            bind-key P \
            new-window -d -c "#{pane_current_path}" -n nvim nvim \; \
            new-window -d -c "#{pane_current_path}" -n yazi yazi \; \
            new-window -d -c "#{pane_current_path}" -n lazygit lazygit \; \
            display-message -d 3000 "Opened: Neovim, Yazi and Lazygit"
        '';
    };
}

