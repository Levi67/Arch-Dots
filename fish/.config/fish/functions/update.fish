function update
    sudo -v; or return
    # EAC/Fortnite setup (see ~/LogsEAC.md): refresh the local [eac-local] repo with the
    # latest CachyOS EAC packages first, so Arch + EAC updates land in the same transaction.
    if test -x /usr/local/bin/eac-repo-sync
        sudo /usr/local/bin/eac-repo-sync
        or echo "WARNING: eac-repo-sync failed (see above), continuing with the normal update"
    end
    sudo pacman -Sy; or return
    # Guard: with --noconfirm, pacman would silently accept "Replace X with cachyos/Y".
    # [cachyos] should not be in pacman.conf at all; if it ever is, only these may come from it:
    set -l allowed cachyos-keyring cachyos-mirrorlist cachyos-eac-signing-key linux-cachyos-eac linux-cachyos-eac-nvidia-open systemd-boot-cachyos-signed
    for line in (pacman -Sup --print-format '%r %n' 2>/dev/null)
        set -l parts (string split ' ' -- $line)
        if test "$parts[1]" = cachyos; and not contains -- $parts[2] $allowed
            echo "STOP: update would pull '$parts[2]' from the CachyOS repo (not allowed). Check ~/LogsEAC.md."
            return 1
        end
    end
    yay -Syu --sudoloop --noconfirm --answerclean None --answerdiff None --answeredit None
end
