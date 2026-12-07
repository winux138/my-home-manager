{
  lib,
  pkgs,
  unstable,
  ...
}:
let
  sessionBackup = pkgs.writeShellApplication {
    name = "pi-session-backup";
    runtimeInputs = [
      unstable.herdr-core
      pkgs.coreutils
      pkgs.jq
      pkgs.rsync
    ];
    text = ''
      # The user manager supplies XDG_RUNTIME_DIR; only use Rodeo's default Core socket.
      export HC_SESSION=default HC_SOCKET="''${XDG_RUNTIME_DIR:?}/herdr-core/default.sock"
      [[ -S $HC_SOCKET ]] || exit 0
      targets=$(timeout 15s hc machine ls --json | jq -r '
        [.machines[]
          | select(.state == "connected" and .via != true)
          | .target
          | strings
          | select(test("\\A[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\\.ona\\.environment\\z"))]
        | unique[]
      ')
      [[ -n $targets ]] || exit 0

      failed=0
      while IFS= read -r host; do
        dest="''${STATE_DIRECTORY:?}/''${host%.ona.environment}"
        install -d -m 700 -- "$dest"
        # shellcheck disable=SC2016 # Expanded by the remote shell.
        if ! timeout --kill-after=5s 45s rsync -rptR --chmod=D700,F600 --ignore-missing-args \
          --include='*/' --include='*.jsonl' --exclude='*' --prune-empty-dirs \
          -e '/usr/bin/ssh -o BatchMode=yes -o ConnectTimeout=10 -o ForwardAgent=no' \
          --rsync-path='cd "$HOME" && PATH="$HOME/.nix-profile/bin:$PATH" rsync' \
          -- "$host:.pi/agent/sessions" "$dest/"; then
          printf 'Pi session backup failed for %s\n' "$host" >&2
          failed=1
        fi
      done <<< "$targets"
      exit "$failed"
    '';
  };
in
{
  systemd.user.services.pi-session-backup = {
    Unit.Description = "Back up Pi sessions from connected Ona VMs";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe sessionBackup;
      StateDirectory = "pi-session-backups";
      StateDirectoryMode = "0700";
      UMask = "0077";
    };
  };
  systemd.user.timers.pi-session-backup = {
    Unit.Description = "Back up Pi sessions every two minutes";
    Timer = {
      OnActiveSec = "2min";
      OnUnitInactiveSec = "2min";
      AccuracySec = "1s";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
