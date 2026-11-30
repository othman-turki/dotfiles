# ~/.config/fish/functions/upall.fish
# List or apply updates from apt, snap, flatpak and firmware, then run chkboot.

# Helper for upall, loaded together with it.
function __upall_section --description 'Print a bold section header for upall'
    echo
    set_color --bold blue
    echo "==> $argv"
    set_color normal
end

# Helper for upall: print the given lines, or "Up to date." when there are none.
function __upall_print --description 'Print update lines for upall, or a note when empty'
    if set --query argv[1]
        printf '%s\n' $argv
    else
        set_color green
        echo 'Up to date.'
        set_color normal
    end
end

function upall --description 'List or apply apt, snap, flatpak and firmware updates'
    argparse h/help a/apply -- $argv; or return

    if set --query _flag_help
        echo 'Usage: upall [--apply]'
        echo
        echo 'Without options, list pending updates from apt, snap, flatpak and fwupd.'
        echo 'Listing needs no sudo; the apt list is as fresh as the last automatic'
        echo 'refresh (apt-daily.timer, twice a day).'
        echo 'With --apply, install them, remove unused packages and runtimes, and'
        echo 'report whether a reboot is needed. Firmware is only listed, never applied.'
        echo
        echo '  -a, --apply  install updates instead of listing them'
        echo '  -h, --help   show this help'
        return 0
    end

    # Names of steps that failed. The run goes on to the next source either way.
    set --local failed

    if type --query apt
        __upall_section apt
        if set --query _flag_apply
            sudo apt update; or set --append failed 'apt update'
            sudo apt upgrade; or set --append failed 'apt upgrade'
            sudo apt autoremove; or set --append failed 'apt autoremove'
        else
            # stderr is dropped to hide apt's "no stable CLI" warning, which it
            # prints whenever its output is captured.
            set --local apt_out (apt list --upgradable 2>/dev/null)
            if test $status -eq 0
                __upall_print (string match --invert --regex '^Listing' -- $apt_out)
            else
                set --append failed 'apt list'
            end
        end
    end

    if type --query snap
        __upall_section snap
        if set --query _flag_apply
            sudo snap refresh; or set --append failed 'snap refresh'
        else
            snap refresh --list; or set --append failed 'snap list'
        end
    end

    if type --query flatpak
        __upall_section flatpak
        if set --query _flag_apply
            flatpak update; or set --append failed 'flatpak update'
            flatpak uninstall --unused; or set --append failed 'flatpak cleanup'
        else
            set --local flatpak_out (flatpak remote-ls --updates)
            if test $status -eq 0
                __upall_print $flatpak_out
            else
                set --append failed 'flatpak list'
            end
        end
    end

    if type --query fwupdmgr
        __upall_section firmware
        # Listed only. Apply by hand with `fwupdmgr update`.
        # --json turns off fwupdmgr's prompts, so its output can be captured.
        set --local fw_out (fwupdmgr get-updates --json 2>/dev/null)
        # Save the status at once; exit status 2 means there is nothing to update.
        set --local fw_status $status
        if not contains -- $fw_status 0 2
            set --append failed 'firmware check'
        else if string join '' -- $fw_out | string match --quiet --regex '"Devices"\s*:\s*\[\s*\]'
            or test $fw_status -eq 2
            __upall_print
        else
            echo 'Firmware updates available. Details: fwupdmgr get-updates'
        end
    end

    __upall_section reboot
    # chkboot returns 1 when no reboot is needed, so its status is ignored.
    chkboot

    # Name the failed steps. Answering "n" at a prompt also shows up here,
    # because apt and flatpak exit with an error when cancelled.
    if set --query failed[1]
        echo
        set_color --bold red
        echo 'Failed or cancelled:' (string join ', ' $failed)
        set_color normal
        return 1
    end
end
