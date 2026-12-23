{
  config,
  lib,
  pkgs,
  piPackage,
  ...
}:
let
  piAgentDir = ".pi/agent";
  piAgentPath = "${config.home.homeDirectory}/${piAgentDir}";
  # ASD-STE100 word lists, made by the user from their own copy of the standard.
  # ASD forbids reproduction in whole or in part, so the data never enters git or
  # the store. Home Manager only creates the directory and publishes the path.
  steDataPath = "${config.home.homeDirectory}/.local/share/ste";
  piSettingsPath = "${piAgentPath}/settings.json";
  # Delete this list together with its cleanup command after every host has migrated.
  legacyPiFiles = map (path: "${piAgentPath}/${path}") [
    "agents/checker.md"
    "agents/planner.md"
    "agents/reviewer.md"
    "agents/scout.md"
    "agents/worker.md"
    "prompts/implement-and-review.md"
    "prompts/implement.md"
    "prompts/scout-and-plan.md"
    "extensions/subagent/agents.ts"
    "extensions/subagent/index.ts"
  ];
  settings = (pkgs.formats.json { }).generate "pi-settings.json" {
    lastChangelogVersion = piPackage.version;
    defaultProvider = "github-copilot";
    defaultModel = "gemini-4-carbon";
    defaultThinkingLevel = "max";
    enableInstallTelemetry = false;
    hideThinkingBlock = false;
    npmCommand = [ "${pkgs.nodejs}/bin/npm" ];
    packages = [
      "npm:pi-subagents@0.91.0"
    ];
    # Keep disabled skills on disk. Remove these exclusions to re-enable discovery.
    skills = [
      "-skills/simple-english/SKILL.md"
      "-skills/kem-reply/SKILL.md"
      "-skills/ponytail/SKILL.md"
    ];
    theme = "dark";
  };
in
{
  home.packages = [ piPackage ];

  home.sessionVariables = {
    # Pin pi's default for new login sessions; running processes retain inherited values.
    PI_CODING_AGENT_DIR = piAgentPath;
    PI_SKIP_VERSION_CHECK = "1";
    PI_TELEMETRY = "0";
    STE_DATA_DIR = steDataPath;
  };

  home.file = {
    "${piAgentDir}/AGENTS.md" = {
      source = ./pi/AGENTS.md;
      force = true;
    };

    "${piAgentDir}/preferences" = {
      source = ./pi/preferences;
      force = true;
      recursive = true;
    };

    "${piAgentDir}/skills" = {
      source = ./pi/skills;
      force = true;
      recursive = true;
    };
  };

  home.activation.preparePiAgentDir =
    lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
      ''
        # Agent directory contains credentials and session data.
        run install -d -m700 ${lib.escapeShellArg piAgentPath}
        # Remove exact pre-Home-Manager resources; retire with legacyPiFiles above.
        run rm -f ${lib.escapeShellArgs legacyPiFiles}
        # Holds a copyrighted standard; keep it private and out of every repository.
        run install -d -m700 ${lib.escapeShellArg steDataPath}
      '';

  home.activation.writePiSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run install -Dm600 ${settings} ${lib.escapeShellArg piSettingsPath}
  '';
}
