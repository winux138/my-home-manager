{ pkgs, ... }:
{
  programs.nvf = {
    enable = true;
    enableManpages = true;

    settings.vim = {
      viAlias = false;
      vimAlias = true;

      searchCase = "smart";
      options.scrolloff = 5;
      options.wrap = false;
      options.colorcolumn = "80,120";
      options.autoread = true;

      clipboard = {
        enable = true;
        providers.wl-copy.enable = true;
        registers = "unnamedplus";
      };

      # plugins to explore:
      # - https://github.com/SmiteshP/nvim-navic
      # - https://github.com/hasansujon786/nvim-navbuddy

      statusline.lualine.enable = true;
      telescope.enable = true;
      autocomplete.nvim-cmp = {
        enable = true;
        setupOpts.completion.completeopt = "fuzzy,menu,popup";
      };
      dashboard.alpha.enable = true;
      notes.todo-comments.enable = true;

      binds = {
        whichKey = {
          enable = true;
          register."<leader>a" = "+AI";
        };
        # cheatsheet.enable = true;
      };

      git = {
        enable = true;
        neogit.enable = true;
      };

      utility = {
        motion.flash-nvim.enable = true;
        surround.enable = true;
        multicursors.enable = true;
      };

      extraPlugins = {
        # required for zenbones
        lush.package = pkgs.vimPlugins.lush-nvim;
        zenbones = {
          package = pkgs.vimPlugins.zenbones-nvim;
          setup = ''
            vim.cmd('colorscheme neobones')
            vim.cmd('set background=light')
          '';
        };
        photon = {
          package = pkgs.vimUtils.buildVimPlugin {
            pname = "photon";
            version = "1.0.0";
            src = pkgs.fetchFromGitHub {
              owner = "axvr";
              repo = "photon.vim";
              rev = "master";
              hash = "sha256-kM7WP03uE20yr0nCusB3ncHzgtEYxqNzoNoQGen9p+o=";
            };
          };
          # setup = ''
          #   vim.cmd('colorscheme antiphoton')
          #   vim.cmd('set background=light')
          # '';
        };
        nvim-99 = {
          package = pkgs.vimUtils.buildVimPlugin {
            pname = "99";
            version = "0-unstable-2026-04-20";
            src = pkgs.fetchFromGitHub {
              owner = "ThePrimeagen";
              repo = "99";
              rev = "c17422457027c913c76c75a921fca1e623d2678e";
              hash = "sha256-iilpiG81kHIv7Y0qvPzZOanNA0lsPotlB18cvtmTy0o=";
            };
            # Unused dead file upstream requiring non-existent 99.editor.treesitter.
            nvimSkipModules = [ "99.editor.lsp" ];
          };
          setup = ''
            local _99 = require("99")

            local PiProvider = setmetatable({}, { __index = _99.Providers.BaseProvider })

            function PiProvider._build_command(_, query, context)
              return {
                "pi",
                "--print",
                "--no-session",
                "--no-context-files",
                "--no-extensions",
                "--no-skills",
                "--model",
                context.model,
                "--",
                query,
              }
            end

            function PiProvider._get_provider_name()
              return "PiProvider"
            end

            function PiProvider._get_default_model()
              return "github-copilot/gemini-4-carbon"
            end

            function PiProvider.fetch_models(callback)
              vim.system({ "pi", "--list-models" }, { text = true }, function(obj)
                vim.schedule(function()
                  if obj.code ~= 0 then
                    callback(nil, "Failed to fetch models from pi")
                    return
                  end
                  local models = {}
                  for _, line in ipairs(vim.split(obj.stdout, "\n", { trimempty = true })) do
                    local provider, model = line:match("^(%S+)%s+(%S+)")
                    if provider and model and provider ~= "provider" then
                      table.insert(models, provider .. "/" .. model)
                    end
                  end
                  callback(models, nil)
                end)
              end)
            end

            _99.Providers.PiProvider = PiProvider

            -- nvf lazy-loads nvim-cmp on InsertEnter; load before 99 registers its cmp source.
            require("lz.n").trigger_load("nvim-cmp")

            _99.setup({
              provider = PiProvider,
              tmp_dir = "./tmp",
              display_errors = true,
              md_files = {
                "AGENTS.md",
              },
              completion = {
                source = "cmp",
                custom_rules = {
                  "~/.pi/agent/skills/",
                },
              },
            })

            vim.keymap.set("n", "<leader>as", function()
              _99.search()
            end, { desc = "Search [99]" })

            vim.keymap.set("v", "<leader>av", function()
              _99.visual()
            end, { desc = "Visual rewrite [99]" })

            vim.keymap.set("n", "<leader>aw", function()
              _99.vibe()
            end, { desc = "Vibe work [99]" })

            vim.keymap.set("n", "<leader>ao", function()
              _99.open()
            end, { desc = "Open results [99]" })

            vim.keymap.set("n", "<leader>ax", function()
              _99.stop_all_requests()
            end, { desc = "Stop requests [99]" })

            vim.keymap.set("n", "<leader>am", function()
              require("lz.n").trigger_load("telescope")
              require("99.extensions.telescope").select_model()
            end, { desc = "Select model [99]" })

            vim.keymap.set("n", "<leader>al", function()
              _99.view_logs()
            end, { desc = "View logs [99]" })
          '';
        };
      };

      lsp = {
        enable = true;
        servers.rust-analyzer.settings."rust-analyzer" = {
          cargo.allFeatures = true;
          procMacro.enable = true;
        };
      };
      languages = {
        enableTreesitter = true;
        enableFormat = true;

        json.enable = true;
        nix.enable = true;
        python.enable = true;
        rust = {
          enable = true;
          extensions.crates-nvim.enable = true;
        };
        typescript.enable = true;
        clang.enable = true;
      };
    };
  };
}
