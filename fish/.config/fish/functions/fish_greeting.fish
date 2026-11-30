# ~/.config/fish/functions/fish_greeting.fish
# Show system information when a new terminal opens.

function fish_greeting --description 'Display system information'
    # Keep the VS Code terminal clean.
    test "$TERM_PROGRAM" = vscode; and return

    # The logo and info side by side need about 102 columns (47 + 55) and
    # 20 rows; window-width in config.ghostty is set to fit. Smaller
    # terminals, such as Ghostty splits, show no greeting.
    test "$COLUMNS" -lt 104; and return
    test "$LINES" -lt 24; and return

    fastfetch
end
