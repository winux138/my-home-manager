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

      statusline.lualine = {
        enable = true;
        # Append to nvf's default diff component instead of replacing it.
        setupOpts.sections.lualine_c = pkgs.lib.mkOptionDefault (
          pkgs.lib.mkAfter [ "g:gitsigns_base_label" ]
        );
      };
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

      visuals.fidget-nvim.enable = true;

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

      luaConfigPost = ''
        do
          local function git_lines(args, cwd)
            local res = vim.system(vim.list_extend({ "git" }, args), { cwd = cwd, text = true }):wait()
            if res.code ~= 0 then
              return nil, vim.trim(res.stderr or "")
            end
            return vim.split(res.stdout or "", "\n", { trimempty = true })
          end

          local function repo_root()
            local name = vim.api.nvim_buf_get_name(0)
            local dir = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
            local root = vim.fs.root(dir, ".git")
            if root then
              return root
            end
            local lines = git_lines({ "rev-parse", "--show-toplevel" }, dir)
            return lines and lines[1] or nil
          end

          local function load_gitsigns()
            require("lz.n").trigger_load("gitsigns-nvim")
            return require("gitsigns")
          end

          local function refresh_lualine()
            local ok, ll = pcall(require, "lualine")
            if ok then
              ll.refresh({ place = { "statusline" } })
            end
          end

          local function apply_base(rev, label, root)
            if rev then
              local lines, err = git_lines({ "rev-parse", "--verify", rev .. "^{tree}" }, root)
              if not lines or not lines[1] then
                vim.notify("Invalid git revision: " .. rev .. (err and err ~= "" and (" (" .. err .. ")") or ""), vim.log.levels.ERROR)
                return
              end
            end

            -- change_base(nil, ...) resets to the index and still calls back.
            load_gitsigns().change_base(rev, true, function(err)
              vim.schedule(function()
                if err then
                  vim.notify("DiffBase failed: " .. err, vim.log.levels.ERROR)
                  return
                end
                local shown = label or rev
                vim.g.gitsigns_base_label = shown and ("[base: " .. shown .. "]") or nil
                refresh_lualine()
                vim.notify("Diff base: " .. (shown or "index"))
              end)
            end)
          end

          local function default_branch(root)
            local head_ref = git_lines({ "symbolic-ref", "--short", "refs/remotes/origin/HEAD" }, root)
            if head_ref and head_ref[1] then
              return head_ref[1]:gsub("^origin/", "")
            end
            for _, cand in ipairs({ "main", "master" }) do
              if git_lines({ "rev-parse", "--verify", cand .. "^{commit}" }, root) then
                return cand
              end
            end
            return nil
          end

          local function pick_base()
            local root = repo_root()
            if not root then
              vim.notify("Not inside a git repository", vim.log.levels.WARN)
              return
            end

            local items = {
              { label = "index (reset)", rev = nil },
            }
            local seen = {}

            local def = default_branch(root)
            if def then
              local mb = git_lines({ "merge-base", def, "HEAD" }, root)
              if mb and mb[1] then
                items[#items + 1] = {
                  label = "merge-base " .. def .. " (" .. mb[1]:sub(1, 7) .. ")",
                  rev = mb[1],
                  short = "mb:" .. def,
                }
              end
            end

            local refs = git_lines({
              "for-each-ref",
              "--sort=-committerdate",
              "--format=%(if)%(symref)%(then)%(else)%(refname:short)%(end)",
              "refs/heads",
              "refs/tags",
              "refs/remotes",
            }, root) or {}
            for _, ref in ipairs(refs) do
              if ref ~= "" and not seen[ref] then
                seen[ref] = true
                items[#items + 1] = { label = ref, rev = ref }
              end
            end

            local commits = git_lines({ "log", "-n", "20", "--format=%h %s" }, root) or {}
            for _, line in ipairs(commits) do
              local sha = line:match("^(%S+)")
              if sha and not seen[sha] then
                seen[sha] = true
                items[#items + 1] = { label = line, rev = sha, short = sha }
              end
            end

            items[#items + 1] = { label = "Custom rev...", custom = true }

            vim.ui.select(items, {
              prompt = "Diff reference rev (project): ",
              format_item = function(item)
                return item.label
              end,
            }, function(choice)
              if not choice then
                return
              end
              if choice.custom then
                vim.ui.input({ prompt = "Git revision: " }, function(input)
                  local rev = input and vim.trim(input) or ""
                  if rev ~= "" then
                    apply_base(rev, nil, root)
                  end
                end)
                return
              end
              apply_base(choice.rev, choice.short or choice.rev, root)
            end)
          end

          vim.api.nvim_create_user_command("DiffBase", function(opts)
            local arg = vim.trim(opts.args or "")
            if arg == "" then
              pick_base()
              return
            end
            if arg == "reset" or arg == "index" then
              apply_base(nil)
              return
            end
            local root = repo_root()
            if not root then
              vim.notify("Not inside a git repository", vim.log.levels.WARN)
              return
            end
            apply_base(arg, nil, root)
          end, {
            nargs = "?",
            complete = function(arglead)
              local root = repo_root()
              local out = { "reset" }
              if root then
                local refs = git_lines({
                  "for-each-ref",
                  "--sort=-committerdate",
                  "--format=%(if)%(symref)%(then)%(else)%(refname:short)%(end)",
                  "refs/heads",
                  "refs/tags",
                  "refs/remotes",
                }, root) or {}
                vim.list_extend(out, refs)
              end
              return vim.tbl_filter(function(x)
                return x ~= "" and vim.startswith(x, arglead)
              end, out)
            end,
          })

          vim.keymap.set("n", "<leader>hB", pick_base, { desc = "Set project diff base [Gitsigns]" })
        end
      '';
    };
  };
}
