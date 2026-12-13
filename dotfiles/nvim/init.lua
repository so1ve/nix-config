local g = vim.g
local opt = vim.opt

local map = vim.keymap.set
local autocmd = vim.api.nvim_create_autocmd
local command = vim.api.nvim_create_user_command

g.mapleader = " "
g.maplocalleader = " "
g.lean_config = { mappings = false }

vim.loader.enable()

vim.cmd.colorscheme("undefined")

-- #############################
-- # Options                   #
-- #############################

g.loaded_python3_provider = 0
g.loaded_node_provider = 0
g.loaded_ruby_provider = 0
g.loaded_perl_provider = 0

g.loaded_2html_plugin = 1
g.loaded_gzip = 1
g.loaded_matchit = 1
g.loaded_matchparen = 1
g.loaded_netrw = 1
g.loaded_netrwPlugin = 1
-- Neovim introduced a lightweight directory viewer plugin recently, but we don't want to use it because we have our own file explorer mini.files
g.loaded_nvim_dir_plugin = 1
g.loaded_remote_plugins = 1
g.loaded_spellfile_plugin = 1
g.loaded_tarPlugin = 1
g.loaded_tutor_mode_plugin = 1
g.loaded_zipPlugin = 1

-- ui
opt.termguicolors = true
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.laststatus = 3
opt.showcmdloc = "statusline"
opt.showmode = false
opt.title = true
opt.titlestring = "nvim: %t"
opt.winborder = "rounded"

-- interaction
opt.mouse = "a"
opt.mousemodel = "extend"
opt.clipboard = "unnamedplus"
opt.virtualedit = "block"
opt.confirm = true

-- shell
opt.shell = "fish"

-- scrolling
opt.scrolloff = 3
opt.sidescrolloff = 3
opt.jumpoptions = "view"
opt.mousescroll = "ver:1,hor:6"
opt.smoothscroll = true

-- wrapping
opt.linebreak = true
opt.breakindent = true

-- folds
opt.foldcolumn = "1"
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldmethod = "expr"
opt.foldexpr = vim.treesitter.foldexpr

local function append_fold_virtual_text(chunks, line_text, line_number, column_offset)
  if not column_offset then
    column_offset = 0
  end

  local chunk_text = ""
  local current_highlight

  for index = 1, #line_text do
    local char = line_text:sub(index, index)
    local captures = vim.treesitter.get_captures(0, { line_number, column_offset + index - 1 })
    local capture = captures[#captures]

    if capture then
      local next_highlight = "@" .. capture.capture

      if next_highlight ~= current_highlight then
        table.insert(chunks, { chunk_text, current_highlight })
        chunk_text = ""
        current_highlight = nil
      end

      chunk_text = chunk_text .. char
      current_highlight = next_highlight
    else
      chunk_text = chunk_text .. char
    end
  end

  table.insert(chunks, { chunk_text, current_highlight })
end

opt.foldtext = function()
  local folded_line_count = vim.v.foldend - vim.v.foldstart
  local start_line = vim.fn.getline(vim.v.foldstart):gsub("\t", string.rep(" ", vim.o.tabstop))
  local end_line = vim.fn.getline(vim.v.foldend)
  local trimmed_end_line = vim.trim(end_line)
  local chunks = {}

  append_fold_virtual_text(chunks, start_line, vim.v.foldstart - 1)
  table.insert(chunks, { " ... ", "Delimiter" })
  append_fold_virtual_text(chunks, trimmed_end_line, vim.v.foldend - 1, #(end_line:match("^(%s+)") or ""))
  table.insert(chunks, { ("   󰁂 %d lines"):format(folded_line_count), "Comment" })

  return chunks
end
opt.fillchars = {
  foldopen = "",
  foldclose = "",
  fold = " ",
  foldsep = " ",
  diff = "╱",
  eob = " ",
}

-- indentation
opt.tabstop = 2
opt.shiftwidth = 2
opt.softtabstop = 2
opt.expandtab = true

-- whitespace
opt.list = true
opt.listchars = {
  lead = "·",
  precedes = "<",
  extends = ">",
  tab = "» ",
  trail = "·",
  nbsp = "␣",
}

-- search
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"
opt.gdefault = true

-- splits
opt.equalalways = false
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"

-- files
opt.undofile = true
opt.swapfile = false

-- sessions
opt.sessionoptions = { "buffers", "curdir", "folds", "help", "tabpages", "winsize", "winpos", "localoptions" }

-- responsiveness
opt.updatetime = 250
opt.timeoutlen = 500
opt.ttimeoutlen = 10

-- messages
opt.messagesopt = "wait:1000,history:500,progress:c"

-- #############################
-- # UI2                       #
-- #############################

require("vim._core.ui2").enable()

-- #############################
-- # Plugins                   #
-- #############################

local gh = function(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  gh("so1ve/tiny-treesitter.nvim"),
  gh("nvim-mini/mini.nvim"),
  gh("folke/snacks.nvim"),
  gh("mrjones2014/codesettings.nvim"),
  gh("Julian/lean.nvim"),
  gh("saghen/filler-begone.nvim"),
  gh("adriankarlen/smart-splits-backend-herdr"),
}, { confirm = false, load = true })

vim.pack.add({
  gh("so1ve/tiny-age.nvim"),
  gh("so1ve/tiny-gitignore.nvim"),
  gh("so1ve/tiny-gitref.nvim"),
  gh("so1ve/tiny-image.nvim"),
  gh("so1ve/tiny-comment.nvim"),
  gh("so1ve/tiny-md.nvim"),
  { src = gh("so1ve/codesnap.nvim"), version = "v3.0.0-beta.1" },
  { src = gh("saghen/blink.cmp"), version = vim.version.range("1.*") },
  gh("stevearc/conform.nvim"),
  gh("folke/persistence.nvim"),
  gh("nvim-lualine/lualine.nvim"),
  gh("zbirenbaum/copilot.lua"),
  gh("gbprod/yanky.nvim"),
  gh("Wansmer/treesj"),
  gh("NeogitOrg/neogit"),
  gh("esmuellert/codediff.nvim"),
  gh("niekdomi/conflict.nvim"),
  gh("FabijanZulj/blame.nvim"),
  gh("MagicDuck/grug-far.nvim"),
  gh("DrKJeff16/wezterm-types"),
  gh("Saecki/crates.nvim"),
  gh("mrjones2014/smart-splits.nvim"),
  gh("MeanderingProgrammer/render-markdown.nvim"),
  gh("neovim/nvim-lspconfig"),
  gh("b0o/schemastore.nvim"),
  gh("nvim-treesitter/nvim-treesitter-textobjects"),
  gh("ThePrimeagen/refactoring.nvim"),
  gh("lewis6991/async.nvim"),
  gh("nvim-treesitter/nvim-treesitter-context"),
  gh("windwp/nvim-ts-autotag"),
  gh("folke/trouble.nvim"),
  gh("so1ve/code-action-menu.nvim"),
  gh("so1ve/noicelet.nvim"),
  gh("so1ve/panels.nvim"),
  gh("nvzone/volt"),
  gh("nvzone/menu"),
}, { confirm = false, load = false })

local smart_splits = require("smart-splits")
smart_splits.setup({
  mux = {
    backend = "smart-splits-backend-herdr",
  },
  move = {
    at_edge = "stop",
  },
  resize = {
    amount = 1,
  },
})

local safely = require("mini.misc").safely

local function plugin_path(name)
  return vim.pack.get({ name }, { info = false })[1].path
end

local function load_plugins(when, names, configure)
  safely(when, function()
    for _, name in ipairs(type(names) == "table" and names or { names }) do
      vim.cmd.packadd(name)
    end

    if configure then
      configure()
    end
  end)
end

-- #############################
-- # Diagnostics               #
-- #############################

vim.diagnostic.config({
  float = {
    close_events = { "BufHidden", "CursorMoved", "CursorMovedI", "InsertCharPre" },
    format = function(diagnostic)
      return diagnostic.message:gsub("\n", " \n") .. (diagnostic.code and "" or " ")
    end,
    header = "",
    max_width = 80,
    source = "if_many",
    suffix = function(diagnostic)
      return diagnostic.code and (" [" .. diagnostic.code .. "] ") or "", "Comment"
    end,
  },
  severity_sort = true,
  virtual_text = true,
})

-- #############################
-- # Filetypes                 #
-- #############################

vim.g.filetype_typ = "typst"

vim.filetype.add({
  extension = {
    json5 = "jsonc",
  },
  filename = {
    ["compose.yaml"] = "yaml.docker-compose",
    ["compose.yml"] = "yaml.docker-compose",
    ["docker-compose.yaml"] = "yaml.docker-compose",
    ["docker-compose.yml"] = "yaml.docker-compose",
  },
  pattern = {
    [".*/%.github/workflows/[^/]+%.ya?ml%..*"] = { "yaml", { priority = 1 } },
    [".*/%.github/workflows/[^/]+%.ya?ml"] = "yaml.github-actions",
    ["compose%..*%.ya?ml"] = "yaml.docker-compose",
    ["docker%-compose%..*%.ya?ml"] = "yaml.docker-compose",
  },
})

load_plugins("now", { "tiny-age.nvim" }, function()
  require("tiny-age").setup({
    identities = { vim.fn.expand("~/.config/agenix/identity") },
    recipients = require("tiny-age.agenix").from_file("~/Develop/projects/so1ve/nix-hosts/secrets/secrets.nix"),
  })
end)

-- #############################
-- # ftplugins                 #
-- #############################

autocmd("FileType", {
  pattern = { "tex", "typst" },
  callback = function()
    vim.opt_local.formatoptions:remove("r")
    vim.opt_local.formatoptions:append("o")
  end,
})

autocmd("FileType", {
  pattern = "lean",
  callback = function(event)
    map("n", "<leader>li", "<cmd>LeanInfoviewToggle<CR>", {
      buffer = event.buf,
      desc = "Toggle Lean infoview",
    })
  end,
})

autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.conceallevel = 0
  end,
})

autocmd("FileType", {
  pattern = "vue",
  callback = function()
    vim.opt_local.formatoptions:append("ro")

    -- Vue's bundled ftplugin only declares HTML comments. Include C-style comments so
    -- JSDoc blocks inside <script> keep Vim's native star continuation behavior.
    vim.bo.comments = table.concat({
      "sO:* -",
      "mO:*  ",
      "exO:*/",
      "s1:/*",
      "mb:*",
      "ex:*/",
      "://",
      "s:<!--",
      "m:    ",
      "e:-->",
    }, ",")
  end,
})

autocmd("FileType", {
  pattern = { "css", "scss", "html", "vue", "svelte" },
  callback = function()
    vim.opt_local.iskeyword:append("-")
  end,
})

-- #############################
-- # Ignored Files             #
-- #############################

load_plugins("now", { "tiny-gitignore.nvim" }, function()
  require("tiny-gitignore").setup()
end)

local is_ignored = require("tiny-gitignore").is_ignored

-- #############################
-- # Completion                #
-- #############################

load_plugins("now", { "render-markdown.nvim", "tiny-md.nvim" }, function()
  require("render-markdown").setup({
    file_types = {},
  })
  require("tiny-md").setup({
    render_markdown = {
      bullet = { enabled = false },
      html = {
        comment = { conceal = false },
      },
    },
  })
end)

load_plugins("now", { "tiny-gitref.nvim", "blink.cmp" }, function()
  require("tiny-gitref").setup()

  require("blink.cmp").setup({
    appearance = {
      kind_icons = {
        Array = "",
        Boolean = "",
        Class = "",
        Color = "",
        Constant = "",
        Constructor = "",
        Enum = "",
        EnumMember = "",
        Event = "",
        Field = "",
        File = "",
        Folder = "",
        Function = "",
        Interface = "",
        Key = "",
        Keyword = "",
        Method = "",
        Module = "",
        Namespace = "",
        Null = "",
        Number = "",
        Object = "",
        Operator = "",
        Package = "",
        Property = "",
        Reference = "",
        Snippet = "",
        String = "",
        Struct = "",
        Text = "",
        TypeParameter = "",
        Unit = "",
        Value = "",
        Variable = "",
      },
    },
    snippets = {
      preset = "mini_snippets",
    },
    keymap = {
      preset = "none",
      ["<Tab>"] = {
        "select_and_accept",
        function()
          local suggestion = require("copilot.suggestion")
          if not suggestion.is_visible() then
            return false
          end
          suggestion.accept()
          return true
        end,
        "fallback",
      },
      ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
      ["<C-d>"] = { "scroll_documentation_down", "scroll_signature_down", "fallback" },
      ["<C-u>"] = { "scroll_documentation_up", "scroll_signature_up", "fallback" },
      ["<C-n>"] = { "select_next", "show" },
      ["<C-p>"] = { "select_prev", "show" },
      ["<Up>"] = { "select_prev", "fallback" },
      ["<Down>"] = { "select_next", "fallback" },
      ["<C-e>"] = { "hide", "fallback" },
    },
    cmdline = {
      keymap = {
        ["<Tab>"] = { "show", "accept" },
        ["<C-n>"] = { "select_next", "show" },
        ["<C-p>"] = { "select_prev", "show" },
      },
      completion = {
        menu = {
          auto_show = true,
        },
      },
    },
    completion = {
      menu = {
        draw = {
          gap = 2,
          treesitter = { "lsp" },
          columns = { { "kind_icon" }, { "label" }, { "detail" }, { "kind" } },
          components = {
            detail = {
              width = { max = 30 },
              text = function(ctx)
                local detail = ctx.item and ctx.item.detail

                if type(detail) ~= "string" then
                  return ""
                end

                return detail:match("^[^\r\n]+") or ""
              end,
              highlight = "BlinkCmpLabelDetail",
            },
            kind = {
              text = function(ctx)
                return ctx.kind or ""
              end,
              highlight = "Comment",
            },
          },
        },
      },
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 0,
        draw = require("tiny-md.blink").draw,
        window = {
          desired_min_width = 24,
          desired_min_height = 5,
          direction_priority = {
            menu_north = { "e", "n", "s" },
            menu_south = { "e", "s", "n" },
          },
        },
      },
    },
    sources = {
      default = { "gitref", "lsp", "path", "snippets", "buffer" },
      providers = {
        gitref = {
          module = "tiny-gitref",
          name = "GitRef",
        },
        lsp = {
          transform_items = function(ctx, items)
            if
              vim.bo[ctx.bufnr].filetype ~= "toml"
              or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(ctx.bufnr), ":t") ~= "Cargo.toml"
            then
              return items
            end

            return vim
              .iter(items)
              :filter(function(item)
                return item.client_name ~= "crates.nvim"
                  or (item.kind_name ~= "Version" and item.kind_name ~= "Feature")
              end)
              :totable()
          end,
        },
        snippets = {
          opts = {
            use_items_cache = true,
            use_label_description = true,
          },
        },
      },
    },
    signature = {
      enabled = true,
    },
  })
end)

-- #############################
-- # Project Settings          #
-- #############################

local Control = require("codesettings.extensions").Control

require("codesettings").setup({
  loader_extensions = {
    "codesettings.extensions.vscode",
    {
      object = function(root, context)
        local gopls = root.gopls

        if #context.path ~= 0 or type(gopls) ~= "table" then
          return Control.CONTINUE
        end

        for _, source in pairs({ gopls.build, gopls.formatting, gopls.ui }) do
          if type(source) == "table" then
            for key, value in pairs(source) do
              if gopls[key] == nil then
                gopls[key] = value
              end
            end
          end
        end

        return Control.CONTINUE
      end,
    },
  },
  live_reload = true,
})

-- #############################
-- # Formatting                #
-- #############################

vim.env.PRETTIERD_LOCAL_PRETTIER_ONLY = "1"

local prettier = { "prettierd", "prettier", stop_after_first = true }
local deno_root_markers = { "deno.json", "deno.jsonc", "deno.lock" }
local bun_root_markers = { "bun.lock", "bun.lockb", "bunfig.toml" }
local prettier_root_markers = {
  ".prettierrc",
  ".prettierrc.json",
  ".prettierrc.yml",
  ".prettierrc.yaml",
  ".prettierrc.js",
  ".prettierrc.cjs",
  ".prettierrc.mjs",
  "prettier.config.js",
  "prettier.config.cjs",
  "prettier.config.mjs",
  "prettier.config.ts",
}

local function web_formatter(bufnr)
  if vim.fs.root(bufnr, deno_root_markers) then
    return { "deno_fmt" }
  end

  if vim.fs.root(bufnr, bun_root_markers) and not vim.fs.root(bufnr, prettier_root_markers) then
    return { "bun_fmt" }
  end

  return prettier
end

load_plugins("later", "conform.nvim", function()
  require("conform").setup({
    default_format_opts = {
      lsp_format = "fallback",
    },
    formatters_by_ft = {
      cabal = { "cabal_fmt" },
      css = web_formatter,
      fish = { "fish_indent" },
      haskell = { "fourmolu" },
      html = web_formatter,
      javascript = web_formatter,
      javascriptreact = web_formatter,
      json = web_formatter,
      jsonc = web_formatter,
      lua = { "stylua" },
      nix = { "nixfmt" },
      ps1 = { lsp_format = "never" },
      python = { "ruff_organize_imports", "ruff_format" },
      scss = web_formatter,
      toml = prettier,
      typescript = web_formatter,
      typescriptreact = web_formatter,
      vue = prettier,
      yaml = web_formatter,
    },
    formatters = {
      bun_fmt = {
        command = "bun",
        args = { "fmt", "--no-script", "--stdin-filepath", "$FILENAME" },
        cwd = require("conform.util").root_file(bun_root_markers),
      },
      deno_fmt = {
        cwd = require("conform.util").root_file(deno_root_markers),
      },
    },
    format_after_save = function(bufnr)
      if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
        return nil
      end

      return {}
    end,
  })
end)

map({ "n", "v" }, "<leader>cf", function()
  require("conform").format({ async = true })
end, { desc = "Format buffer" })

-- #############################
-- # Copilot                   #
-- #############################

local restart = {
  delay = 5000,
  window = 5 * 60 * 1000,
  limit = 3,
  times = {},
}

local function restart_copilot(code)
  if code == 0 then
    return
  end

  local now = vim.uv.now()

  restart.times = vim
    .iter(restart.times)
    :filter(function(time)
      return now - time <= restart.window
    end)
    :totable()

  if #restart.times >= restart.limit then
    vim.notify(
      "Copilot LSP exited repeatedly; leaving it offline. Run :Copilot enable after the network recovers.",
      vim.log.levels.WARN
    )
    return
  end

  restart.times[#restart.times + 1] = now

  vim.defer_fn(function()
    local ok, err = pcall(vim.cmd, "Copilot enable")
    if not ok then
      vim.notify("Failed to restart Copilot LSP: " .. tostring(err), vim.log.levels.ERROR)
    end
  end, restart.delay)
end

load_plugins("later", "copilot.lua", function()
  require("copilot").setup({
    server = {
      type = "binary",
      custom_server_filepath = "copilot-language-server",
    },
    filetypes = {
      markdown = true,
    },
    panel = { enabled = false },
    suggestion = {
      auto_trigger = true,
      keymap = {
        accept = false,
      },
    },
    server_opts_overrides = {
      on_exit = restart_copilot,
    },
  })

  autocmd("User", {
    pattern = "BlinkCmpMenuOpen",
    callback = function()
      require("copilot.suggestion").dismiss()
      vim.b.copilot_suggestion_hidden = true
    end,
  })

  autocmd("User", {
    pattern = "BlinkCmpMenuClose",
    callback = function()
      vim.b.copilot_suggestion_hidden = false
    end,
  })
end)

-- #############################
-- # Editing                   #
-- #############################

load_plugins("later", "yanky.nvim", function()
  require("yanky").setup({
    highlight = {
      on_put = false,
      timer = 300,
    },
  })
end)

map({ "n", "x" }, "y", "<Plug>(YankyYank)", { desc = "Yank text" })
map({ "n", "x" }, "p", "<Plug>(YankyPutAfter)", { desc = "Put after cursor" })
map({ "n", "x" }, "P", "<Plug>(YankyPutBefore)", { desc = "Put before cursor" })
map({ "n", "x" }, "gp", "<Plug>(YankyGPutAfter)", { desc = "Put after cursor and move cursor" })
map({ "n", "x" }, "gP", "<Plug>(YankyGPutBefore)", { desc = "Put before cursor and move cursor" })
map("n", "<C-p>", "<Plug>(YankyPreviousEntry)", { desc = "Previous yank" })
map("n", "<C-n>", "<Plug>(YankyNextEntry)", { desc = "Next yank" })
map({ "n", "x" }, "<leader>fy", function()
  Snacks.picker.yanky()
end, { desc = "Yank history" })

-- not using mini.splitjoin because it doesn't support rust match arms
--
-- ```
-- match arm {
--     true => {
--         1
--     }
-- }
-- ```
--
-- to
--
-- ```
-- match arm {
--     true => 1
-- }
load_plugins("later", "treesj", function()
  require("treesj").setup({
    use_default_keymaps = false,
  })
end)

map("n", "gs", function()
  require("treesj").toggle()
end, { desc = "Toggle split/join" })

load_plugins("later", "tiny-comment.nvim", function()
  require("tiny-comment").setup()
end)

-- #############################
-- # Codesnap                  #
-- #############################

load_plugins("later", "codesnap.nvim", function()
  require("codesnap").setup({
    snapshot_config = {
      window = { margin = { x = 24, y = 24 } },
      code_config = {
        font_family = "R Maple Mono NF CN",
        breadcrumbs = { font_family = "R Maple Mono NF CN" },
      },
      watermark = { content = "" },
    },
  })

  map("x", "<leader>cs", ":CodeSnap<CR>", { desc = "Copy code snapshot" })
  map("x", "<leader>cS", ":CodeSnapSave ", { desc = "Save code snapshot" })
  map("n", "<leader>cx", "<cmd>CodeSnapCancel<CR>", { desc = "Cancel code snapshot" })
end)

-- #############################
-- # Search and Replace        #
-- #############################

load_plugins("later", "grug-far.nvim", function()
  require("grug-far").setup({
    engines = {
      ripgrep = {
        defaults = {
          flags = "--smart-case",
        },
      },
    },
    keymaps = {
      close = { n = "q" },
      qflist = { n = "<localleader>F" },
      refresh = { n = "<C-r>" },
    },
    startInInsertMode = false,
  })
end)

map({ "n", "x" }, "<leader>sr", function()
  require("panels").open("grug-far", function()
    require("grug-far").open({
      transient = true,
      prefills = { paths = vim.fn.expand("%") },
    })
  end)
end, { desc = "Search and replace current file" })

map({ "n", "x" }, "<leader>sR", function()
  require("panels").open("grug-far", function()
    require("grug-far").open({ transient = true })
  end)
end, { desc = "Search and replace" })

-- #############################
-- # LSP                       #
-- #############################

autocmd("BufReadCmd", {
  pattern = { "jar://*", "jrt://*" },
  callback = function(event)
    local client = assert(vim.lsp.get_clients({ name = "kotlin_lsp" })[1], "Kotlin LSP is not running")
    -- Load the virtual document before a picker moves the cursor to its target.
    local response, err = client:request_sync("workspace/executeCommand", {
      command = "decompile",
      arguments = { event.match },
    }, 10000)
    if not response or response.err then
      error("Could not decompile " .. event.match .. ": " .. (response and response.err.message or err))
    end
    local document = response.result
    if not document or document == vim.NIL then
      error("Kotlin LSP could not find " .. event.match)
    end

    local buf = event.buf
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(document.code, "\n", { plain = true }))
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = document.language
    vim.bo[buf].modified = false
    vim.bo[buf].modifiable = false
    vim.lsp.buf_attach_client(buf, client.id)
  end,
})

local function expand_rust_macro(client, bufnr)
  client:request(
    "rust-analyzer/expandMacro",
    vim.lsp.util.make_position_params(0, client.offset_encoding),
    function(err, result)
      if err then
        vim.notify(err.message or "Failed to expand macro", vim.log.levels.ERROR)
        return
      end

      if not result then
        vim.notify("No macro under cursor", vim.log.levels.INFO)
        return
      end

      vim.schedule(function()
        local expansion_bufnr = vim.api.nvim_create_buf(false, true)

        vim.api.nvim_buf_set_lines(expansion_bufnr, 0, -1, false, vim.split(result.expansion, "\r?\n"))
        vim.bo[expansion_bufnr].bufhidden = "wipe"
        vim.bo[expansion_bufnr].filetype = "rust"
        vim.bo[expansion_bufnr].modifiable = false
        map("n", "q", "<cmd>close<CR>", { buffer = expansion_bufnr, desc = "Close macro expansion" })

        vim.cmd("botright vsplit")
        vim.api.nvim_win_set_buf(0, expansion_bufnr)
      end)
    end,
    bufnr
  )
end

local inlay_hint_filetypes = {
  "rust",
}

local function configure_lsp_buffer(event)
  local bufnr = event.buf
  local client = vim.lsp.get_client_by_id(event.data.client_id)

  if not client then
    return
  end

  local function buf_map(lhs, rhs, desc)
    map("n", lhs, rhs, { buffer = bufnr, desc = desc })
  end

  buf_map("K", require("tiny-md.hover").hover, "Hover documentation")
  buf_map("gd", Snacks.picker.lsp_definitions, "Go to definition")
  buf_map("gD", Snacks.picker.lsp_declarations, "Go to declaration")
  buf_map("gi", Snacks.picker.lsp_implementations, "Go to implementation")
  buf_map("gr", Snacks.picker.lsp_references, "References")
  buf_map("gy", Snacks.picker.lsp_type_definitions, "Go to type definition")
  map({ "n", "x" }, "<leader>ca", function()
    require("code-action-menu").code_action()
  end, { buffer = bufnr, desc = "Code action" })

  if client:supports_method(vim.lsp.protocol.Methods.textDocument_documentSymbol, bufnr) then
    buf_map("<leader>fs", Snacks.picker.lsp_symbols, "Document symbols")
  end

  if client:supports_method(vim.lsp.protocol.Methods.workspace_symbol) then
    buf_map("<leader>fS", Snacks.picker.lsp_workspace_symbols, "Workspace symbols")
  end

  if client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, bufnr) then
    if vim.tbl_contains(inlay_hint_filetypes, vim.bo[bufnr].filetype) then
      vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
    end
    buf_map("<leader>ci", function()
      local is_enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
      vim.lsp.inlay_hint.enable(not is_enabled, { bufnr = bufnr })
    end, "Toggle inlay hints")
  end

  buf_map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
end

local tsserver_language_settings = {
  updateImportsOnFileMove = { enabled = "always" },
  suggest = {
    completeFunctionCalls = true,
  },
}

local tsc_7_cache = {}

local function is_tsc_7(bin)
  local exe = vim.fn.exepath(bin)
  if exe == "" then
    return false
  end

  if tsc_7_cache[exe] == nil then
    local out = vim.system({ exe, "--version" }, { text = true }):wait()
    local version = vim.version.parse(out.stdout or "")
    tsc_7_cache[exe] = out.code == 0 and version ~= nil and version.major >= 7
  end

  return tsc_7_cache[exe]
end

local function resolve_tsc_7(root)
  local pkg_path = vim.fs.joinpath(root, "node_modules", "typescript", "package.json")
  local ok, lines = pcall(vim.fn.readfile, pkg_path)
  if ok then
    local decoded, pkg = pcall(vim.json.decode, table.concat(lines, "\n"))
    local version = decoded and pkg.name == "typescript" and vim.version.parse(pkg.version or "")
    if not (version and version.major >= 7) then
      return nil
    end

    local local_tsc = vim.fs.joinpath(root, "node_modules", ".bin", "tsc")
    return vim.fn.executable(local_tsc) == 1 and local_tsc or "tsc"
  end

  for _, bin in ipairs({ "tsc", "tsgo" }) do
    if is_tsc_7(bin) then
      return bin
    end
  end
end

local base_ts_root_dir

local function ts_root_dir(want_ts7)
  base_ts_root_dir = base_ts_root_dir or vim.lsp.config.vtsls.root_dir

  return function(bufnr, on_dir)
    base_ts_root_dir(bufnr, function(root)
      if (resolve_tsc_7(root) ~= nil) == want_ts7 then
        on_dir(root)
      end
    end)
  end
end

local servers = {
  ["*"] = {
    capabilities = {
      workspace = {
        fileOperations = {
          didRename = true,
          willRename = true,
        },
      },
    },
  },
  bashls = {},
  cssls = {},
  dartls = {},
  denols = {},
  docker_compose_language_service = {},
  dockerls = {},
  fish_lsp = {},
  gopls = {},
  gradle_ls = {},
  html = {},
  hls = {
    settings = {
      haskell = {
        cabalFormattingProvider = "cabal-fmt",
        formattingProvider = "fourmolu",
      },
    },
  },
  jdtls = {
    settings = {
      java = {
        jdt = {
          ls = {
            androidSupport = { enabled = true },
          },
        },
        import = {
          gradle = {
            -- Keep the project's Gradle JDK separate from the server's runtime.
            java = { home = vim.env.JAVA_HOME },
          },
        },
      },
    },
  },
  koka = {},
  kotlin_lsp = {
    init_options = {
      defaultSdk = vim.env.JAVA_HOME,
    },
  },
  nixd = {},
  vue_ls = {},
  zls = {},
  clangd = {
    cmd = {
      "clangd",
      "--background-index",
      "--completion-style=detailed",
      "--header-insertion=iwyu",
    },
  },
  jsonls = function()
    return {
      settings = {
        json = {
          format = {
            enable = true,
          },
          schemas = require("schemastore").json.schemas(),
          validate = {
            enable = true,
          },
        },
      },
    }
  end,
  tombi = {
    settings = {
      tombi = {
        extensions = {
          ["tombi-toml/cargo"] = {
            lsp = {
              ["code-action"] = {
                ["update-dependency-to-latest-version"] = {
                  enabled = false,
                },
              },
            },
          },
        },
      },
    },
  },
  yamlls = {
    filetypes = { "yaml", "yaml.github-actions" },
    capabilities = {
      textDocument = {
        foldingRange = {
          dynamicRegistration = false,
          lineFoldingOnly = true,
        },
      },
    },
    before_init = function(_, config)
      config.settings.yaml.schemas =
        vim.tbl_deep_extend("force", config.settings.yaml.schemas or {}, require("schemastore").yaml.schemas())
    end,
    settings = {
      redhat = {
        telemetry = {
          enabled = false,
        },
      },
      yaml = {
        keyOrdering = false,
        format = {
          enable = true,
        },
        validate = true,
        schemaStore = {
          enable = false,
          url = "",
        },
      },
    },
  },
  eslint = {
    filetypes = {
      "javascript",
      "typescript",
      "javascriptreact",
      "typescriptreact",
      "vue",
      "html",
      "markdown",
      "mdc",
      "json",
      "jsonc",
      "toml",
      "yaml",
      "yaml.github-actions",
      "svelte",
      "astro",
    },
    settings = {
      format = false,
      workingDirectory = {
        mode = "location",
      },
    },
  },
  texlab = {
    settings = {
      texlab = {
        latexFormatter = "latexindent",
        latexindent = {
          modifyLineBreaks = false,
        },
      },
    },
  },
  lua_ls = {
    settings = {
      Lua = {
        completion = {
          callSnippet = "Replace",
        },
        codeLens = {
          enable = true,
        },
        diagnostics = {
          globals = { "vim" },
        },
        runtime = {
          path = { "lua/?.lua", "lua/?/init.lua" },
          version = "LuaJIT",
        },
        telemetry = {
          enable = false,
        },
        workspace = {
          checkThirdParty = false,
          library = {
            vim.env.VIMRUNTIME,
            plugin_path("snacks.nvim"),
            plugin_path("mini.nvim"),
            plugin_path("wezterm-types"),
          },
        },
        doc = {
          privateName = { "^_" },
        },
        hint = {
          enable = true,
          setType = false,
          paramType = true,
          paramName = "Disable",
          semicolon = "Disable",
          arrayIndex = "Disable",
        },
      },
    },
  },
  basedpyright = {
    settings = {
      basedpyright = {
        analysis = {
          diagnosticSeverityOverrides = {
            reportUnusedImport = "none",
            reportUnusedVariable = "none",
          },
          typeCheckingMode = "standard",
        },
      },
    },
  },
  ruff = {
    cmd_env = {
      RUFF_TRACE = "messages",
    },
    init_options = {
      settings = {
        fixAll = true,
        logLevel = "error",
        lint = {
          extendSelect = { "I" },
        },
        organizeImports = true,
      },
    },
    on_attach = function(client)
      client.server_capabilities.hoverProvider = false
    end,
  },
  tsc = function()
    return {
      cmd = function(dispatchers, client_config)
        local bin = client_config.root_dir and resolve_tsc_7(client_config.root_dir) or "tsc"
        return vim.lsp.rpc.start({ bin, "--lsp", "--stdio" }, dispatchers, {
          cwd = client_config.cmd_cwd or client_config.root_dir,
          env = client_config.cmd_env,
          detached = client_config.detached,
        })
      end,
      root_dir = ts_root_dir(true),
    }
  end,
  vtsls = function()
    return {
      filetypes = {
        "javascript",
        "javascriptreact",
        "javascript.jsx",
        "typescript",
        "typescriptreact",
        "typescript.tsx",
        "vue",
      },
      root_dir = ts_root_dir(false),
      settings = {
        complete_function_calls = true,
        vtsls = {
          autoUseWorkspaceTsdk = true,
          tsserver = {
            globalPlugins = {
              {
                name = "@vue/typescript-plugin",
                location = vim.env.NVIM_VUE_TYPESCRIPT_PLUGIN_PATH,
                languages = { "vue" },
                configNamespace = "typescript",
                enableForWorkspaceTypeScriptVersions = true,
              },
            },
          },
          experimental = {
            maxInlayHintLength = 30,
            completion = {
              enableServerSideFuzzyMatch = true,
            },
          },
        },
        typescript = tsserver_language_settings,
        javascript = tsserver_language_settings,
      },
    }
  end,
  tinymist = {
    settings = {
      formatterMode = "typstyle",
    },
  },
  rust_analyzer = {
    on_attach = function(client, bufnr)
      map("n", "<leader>ce", function()
        expand_rust_macro(client, bufnr)
      end, { buffer = bufnr, desc = "Expand macro" })
    end,
    settings = {
      ["rust-analyzer"] = {
        cargo = {
          allFeatures = true,
          loadOutDirsFromCheck = true,
          buildScripts = {
            enable = true,
          },
        },
        checkOnSave = true,
        check = {
          command = "clippy",
        },
        diagnostics = {
          enable = true,
        },
        files = {
          exclude = {
            ".direnv",
            ".git",
            ".github",
            ".gitlab",
            ".jj",
            ".venv",
            "bin",
            "node_modules",
            "target",
            "venv",
          },
          watcher = "client",
        },
        procMacro = {
          enable = true,
        },
        rustfmt = {
          rangeFormatting = {
            enable = true,
          },
        },
      },
    },
  },
}

load_plugins("later", "crates.nvim", function()
  require("crates").setup({
    completion = {
      crates = {
        enabled = true,
      },
    },
    lsp = {
      enabled = true,
      actions = true,
      completion = true,
      hover = true,
    },
  })
end)

load_plugins("later", "code-action-menu.nvim", function()
  require("code-action-menu").setup()
end)

load_plugins("later", "noicelet.nvim", function()
  require("noicelet").setup({
    window = {
      x_padding = 10,
      y_padding = 2,
    },
  })
end)

load_plugins("now", { "schemastore.nvim", "nvim-lspconfig" }, function()
  for server_name, config in pairs(servers) do
    config = type(config) == "function" and config() or config
    local before_init = config.before_init

    config.before_init = function(init_params, client_config)
      if before_init then
        before_init(init_params, client_config)
      end
      local loader = require("codesettings").loader()
      if client_config.root_dir then
        loader = loader:root_dir(client_config.root_dir)
      end
      loader:with_local_settings(
        client_config.name == "rust_analyzer" and "rust-analyzer" or client_config.name,
        client_config
      )
    end

    vim.lsp.config(server_name, config)

    if server_name ~= "*" then
      local lsp_name = server_name
      local default_cmd = vim.lsp.config[lsp_name].cmd
      vim.lsp.config(lsp_name, {
        cmd = function(dispatchers, client_config)
          local loader = require("codesettings").loader()
          if client_config.root_dir then
            loader = loader:root_dir(client_config.root_dir)
          end

          local local_cmd = loader:local_settings():get(("nvim-lsp.%s.cmd"):format(lsp_name))
          local cmd = local_cmd or default_cmd
          if type(cmd) == "function" then
            return cmd(dispatchers, client_config)
          end

          return vim.lsp.rpc.start(cmd, dispatchers, {
            cwd = client_config.cmd_cwd or client_config.root_dir,
            env = client_config.cmd_env,
            detached = client_config.detached,
          })
        end,
      })
      vim.lsp.enable(server_name)
    end
  end

  autocmd("LspAttach", {
    callback = configure_lsp_buffer,
  })
end)

-- #############################
-- # Mini                      #
-- #############################

local mini_excluded_filetypes = {
  "bigfile",
  "gitcommit",
  "help",
  "markdown",
}

require("mini.misc").setup_restore_cursor()

local icons = require("mini.icons")
icons.setup()
icons.mock_nvim_web_devicons()

safely("later", function()
  local clue = require("mini.clue")
  local gen_clues = clue.gen_clues

  clue.setup({
    triggers = {
      { mode = { "n", "x" }, keys = "<Leader>" },
      { mode = { "n", "x" }, keys = "g" },
      { mode = { "n", "x" }, keys = "z" },
      { mode = "n", keys = "<C-w>" },
      { mode = "n", keys = "[" },
      { mode = "n", keys = "]" },
      { mode = { "n", "x" }, keys = "'" },
      { mode = { "n", "x" }, keys = "`" },
      { mode = { "n", "x" }, keys = '"' },
      { mode = "i", keys = "<C-x>" },
      { mode = { "i", "c" }, keys = "<C-r>" },
      { mode = { "n", "x" }, keys = "s" },
    },
    clues = {
      { mode = "n", keys = "<Leader>a", desc = "+AI" },
      { mode = "n", keys = "<Leader>b", desc = "+Buffer" },
      { mode = { "n", "x" }, keys = "<Leader>c", desc = "+Code" },
      { mode = "n", keys = "<Leader>d", desc = "+Diagnostics" },
      { mode = "n", keys = "<Leader>f", desc = "+Find" },
      { mode = "n", keys = "<Leader>g", desc = "+Git" },
      { mode = "n", keys = "<Leader>gc", desc = "+Conflicts" },
      { mode = "n", keys = "<Leader>gcn", desc = "Next", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gcp", desc = "Previous", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gcr", desc = "Refresh", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gcc", desc = "Accept current", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gci", desc = "Accept incoming", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gcB", desc = "Accept both", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gcb", desc = "Accept base", postkeys = "<Leader>gc" },
      { mode = "n", keys = "<Leader>gcl", desc = "Files" },
      { mode = "n", keys = "<Leader>gcQ", desc = "Quickfix" },
      { mode = "n", keys = "<Leader>n", desc = "+Notifications" },
      { mode = "n", keys = "<Leader>p", desc = "+Project" },
      { mode = "n", keys = "<Leader>q", desc = "+Quit / Buffer / Window" },
      { mode = "n", keys = "<Leader>r", desc = "+Refactor" },
      { mode = "n", keys = "<Leader>s", desc = "+Search / Scratch" },
      { mode = "n", keys = "<Leader>t", desc = "+Terminal" },
      { mode = "n", keys = "<Leader>u", desc = "+UI" },
      { mode = "n", keys = "<Leader>x", desc = "+Trouble" },
      { mode = { "n", "x" }, keys = "<Leader>y", desc = "+Yank/Paste" },
      { mode = { "n", "x" }, keys = "s", desc = "+Surround" },

      gen_clues.builtin_completion(),
      gen_clues.g(),
      gen_clues.marks(),
      gen_clues.registers(),
      gen_clues.windows({
        submode_move = true,
        submode_navigate = true,
        submode_resize = true,
      }),
      gen_clues.square_brackets(),
      gen_clues.z(),
    },
    window = {
      delay = 300,
      config = {
        width = "auto",
      },
    },
  })
end)

safely("later", function()
  local function disable_buffer_modules(buf)
    if vim.bo[buf].buftype ~= "" or vim.tbl_contains(mini_excluded_filetypes, vim.bo[buf].filetype) then
      vim.b[buf].miniindentscope_disable = true
      vim.b[buf].minicursorword_disable = true
    end
  end

  autocmd({ "BufWinEnter", "FileType" }, {
    callback = function(event)
      disable_buffer_modules(event.buf)
    end,
  })

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    disable_buffer_modules(buf)
  end

  local ai = require("mini.ai")
  local gen_ai_spec = require("mini.extra").gen_ai_spec
  local ts = ai.gen_spec.treesitter
  ai.setup({
    n_lines = 500,
    search_method = "cover",
    custom_textobjects = {
      ["="] = ts({ a = "@assignment.outer", i = "@assignment.inner" }),
      ["/"] = ts({ a = "@comment.outer", i = "@comment.inner" }),
      B = gen_ai_spec.buffer(),
      F = ts({ a = "@call.outer", i = "@call.inner" }),
      I = gen_ai_spec.indent(),
      a = ts({ a = "@parameter.outer", i = "@parameter.inner" }),
      b = ts({ a = "@block.outer", i = "@block.inner" }),
      c = ts({ a = "@class.outer", i = "@class.inner" }),
      f = ts({ a = "@function.outer", i = "@function.inner" }),
      i = ts({ a = "@conditional.outer", i = "@conditional.inner" }),
      r = ts({ a = "@return.outer", i = "@return.inner" }),
      -- intentional: use outer for both because inner is not consistent across languages
      s = ts({ a = "@statement.outer", i = "@statement.outer" }),
    },
  })

  require("mini.git").setup()
  require("mini.align").setup()
  require("mini.pairs").setup({
    mappings = {
      ['"'] = false,
      ["'"] = false,
      ["`"] = false,
    },
  })
  require("mini.surround").setup()
  require("mini.jump").setup()
  require("mini.cursorword").setup({ delay = 0 })
  require("mini.indentscope").setup({
    symbol = "│",
    draw = {
      animation = function()
        return 8
      end,
    },
    mappings = {
      object_scope = "",
      object_scope_with_border = "",
      goto_top = "",
      goto_bottom = "",
    },
  })

  local jump2d = require("mini.jump2d")
  jump2d.setup({
    spotter = jump2d.builtin_opts.word_start.spotter,
    view = { n_steps_ahead = 2 },
    allowed_windows = { not_current = false },
    mappings = { start_jumping = "<leader>j" },
  })

  require("mini.move").setup()
  require("mini.operators").setup({
    replace = { prefix = "gR" },
    sort = { prefix = "" },
  })
  require("mini.trailspace").setup()
  require("mini.bracketed").setup({
    buffer = { suffix = "" },
    comment = { suffix = "" },
    file = { suffix = "" },
    treesitter = { suffix = "" },
  })
end)

safely("later", function()
  local diff = require("mini.diff")

  diff.setup({
    mappings = {
      goto_prev = "[c",
      goto_next = "]c",
    },
  })

  map("n", "<leader>go", function()
    diff.toggle_overlay(0)
  end, { desc = "Toggle diff overlay" })

  map("n", "<leader>gh", function()
    local hunks = diff.export("qf", { scope = "current" })

    if #hunks == 0 then
      vim.notify("No hunks in current file", vim.log.levels.INFO)

      return
    end

    vim.fn.setqflist(hunks, "r")
    vim.cmd.copen()
  end, { desc = "Current file hunks" })
end)

safely("now", function()
  -- User preference set by gh; preserved when reopening the explorer
  local user_show_hidden = false
  -- Temporary override for revealing an ignored file
  local auto_show_hidden = false

  local files = require("mini.files")

  local opts = {
    content = {
      filter = function(entry)
        return user_show_hidden or auto_show_hidden or not is_ignored(entry.path or entry.name)
      end,
      highlight = function(entry)
        if is_ignored(entry.path or entry.name) then
          return "MiniFilesHidden"
        end

        return files.default_highlight(entry)
      end,
    },
    mappings = {
      go_in = "L",
      go_in_plus = "<C-l>",
      go_out = "H",
      go_out_plus = "<C-h>",
      synchronize = "s",
    },
    windows = {
      preview = true,
      width_preview = 40,
    },
  }

  files.setup(opts)

  autocmd("User", {
    pattern = "MiniFilesExplorerOpen",
    callback = function()
      files.set_bookmark("c", vim.fn.stdpath("config"), { desc = "Config" })
      files.set_bookmark("w", vim.fn.getcwd, { desc = "Working directory" })
    end,
  })

  autocmd("User", {
    pattern = "MiniFilesBufferCreate",
    callback = function(args)
      vim.bo[args.data.buf_id].buftype = "acwrite"

      autocmd("BufWriteCmd", {
        buffer = args.data.buf_id,
        callback = function()
          local confirm = vim.fn.confirm
          vim.fn.confirm = function()
            return 1
          end

          files.synchronize()

          vim.fn.confirm = confirm
        end,
      })

      map("n", "<CR>", function()
        files.go_in({ close_on_file = true })
      end, { buffer = args.data.buf_id, desc = "Go in plus" })
      map("n", "J", "j", { buffer = args.data.buf_id, desc = "Move down" })
      map("n", "K", "k", { buffer = args.data.buf_id, desc = "Move up" })
      map("n", "gh", function()
        user_show_hidden = not (user_show_hidden or auto_show_hidden)
        auto_show_hidden = false
        files.refresh(opts)
      end, { buffer = args.data.buf_id, desc = "Toggle hidden entries" })
    end,
  })

  autocmd("User", {
    pattern = "MiniFilesBufferUpdate",
    callback = function(args)
      vim.bo[args.data.buf_id].modified = false
    end,
  })

  autocmd("User", {
    pattern = "TinyGitignoreCacheUpdated",
    callback = function()
      files.refresh(opts)
    end,
  })

  autocmd("User", {
    pattern = "MiniFilesActionDelete",
    callback = function(event)
      Snacks.bufdelete({ file = vim.fs.normalize(event.data.from) })
    end,
  })

  map("n", "<leader>e", function()
    files.close()
    auto_show_hidden = false
    files.open(vim.fn.getcwd(), false)
  end, { desc = "Explore files" })
  map("n", "<leader>E", function()
    files.close()
    auto_show_hidden = false
    local path = vim.api.nvim_buf_get_name(0)
    -- silently ignore if file doesn't exist
    if path == "" or not vim.uv.fs_stat(path) then
      files.open(vim.fn.getcwd(), false)
      return
    end

    auto_show_hidden = is_ignored(path)
    files.open(path, false)
    files.reveal_cwd()
  end, { desc = "Reveal current file" })
end)

safely("later", function()
  -- Match keyword labels followed by a colon or parenthesis, but not dotted access like vim.log.levels.WARN.
  local todo_suffix = "%s*[:%(]"

  local function todo_highlighter(keyword, group)
    return {
      pattern = {
        "^()" .. keyword .. "()" .. todo_suffix,
        "[^%.%w_]()" .. keyword .. "()" .. todo_suffix,
      },
      group = function(buf_id, _, data)
        for _, capture in ipairs(vim.treesitter.get_captures(buf_id, { data.line - 1, data.from_col - 1 })) do
          if capture.capture:find("^comment") then
            return group
          end
        end
      end,
    }
  end

  local hipatterns = require("mini.hipatterns")

  hipatterns.setup({
    highlighters = {
      hex_color = hipatterns.gen_highlighter.hex_color(),

      bug = todo_highlighter("BUG", "MiniHipatternsFixme"),
      fix = todo_highlighter("FIX", "MiniHipatternsFixme"),
      fixit = todo_highlighter("FIXIT", "MiniHipatternsFixme"),
      fixme = todo_highlighter("FIXME", "MiniHipatternsFixme"),
      hack = todo_highlighter("HACK", "MiniHipatternsHack"),
      info = todo_highlighter("INFO", "MiniHipatternsNote"),
      issue = todo_highlighter("ISSUE", "MiniHipatternsFixme"),
      note = todo_highlighter("NOTE", "MiniHipatternsNote"),
      optimize = todo_highlighter("OPTIMIZE", "MiniHipatternsPerf"),
      optim = todo_highlighter("OPTIM", "MiniHipatternsPerf"),
      passed = todo_highlighter("PASSED", "MiniHipatternsTest"),
      perf = todo_highlighter("PERF", "MiniHipatternsPerf"),
      performance = todo_highlighter("PERFORMANCE", "MiniHipatternsPerf"),
      test = todo_highlighter("TEST", "MiniHipatternsTest"),
      testing = todo_highlighter("TESTING", "MiniHipatternsTest"),
      todo = todo_highlighter("TODO", "MiniHipatternsTodo"),
      warn = todo_highlighter("WARN", "MiniHipatternsWarn"),
      warning = todo_highlighter("WARNING", "MiniHipatternsWarn"),
    },
  })
end)

load_plugins("now", "persistence.nvim", function()
  local persistence = require("persistence")
  persistence.setup({ branch = false })

  map("n", "<leader>pr", persistence.load, { desc = "Restore project session" })
  map("n", "<leader>pw", persistence.save, { desc = "Save session" })
  map("n", "<leader>ps", persistence.select, { desc = "Select session" })
  map("n", "<leader>pl", function()
    persistence.load({ last = true })
  end, { desc = "Restore last session" })
end)

-- TODO: reverted to `mini.snippets` again because builtin `vim.snippet` cannot exit session correctly
-- when sessions are nested
safely("later", function()
  local snippets = require("mini.snippets")
  local gen_loader = snippets.gen_loader

  snippets.setup({
    snippets = {
      gen_loader.from_lang({
        lang_patterns = {
          javascriptreact = { "**/javascript.json" },
          typescript = { "**/javascript.json" },
          typescriptreact = { "**/javascript.json" },
          vue = { "**/vue.json", "**/javascript.json" },
        },
      }),
    },
    mappings = {
      expand = "",
      jump_next = "",
      jump_prev = "",
    },
    expand = {
      insert = function(snippet)
        return snippets.default_insert(snippet, {
          empty_tabstop = "",
          empty_tabstop_final = "",
        })
      end,
    },
  })

  autocmd("ModeChanged", {
    pattern = "*:n",
    callback = function()
      while snippets.session.get() do
        snippets.session.stop()
      end
    end,
  })
end)

load_plugins("now", "lualine.nvim", function()
  local lualine = require("lualine")
  local folder_icon, folder_highlight = icons.get("default", "directory")

  local function show_metadata()
    return vim.o.columns >= 120 and vim.bo.buftype == ""
  end

  lualine.setup({
    options = {
      component_separators = "",
    },
    sections = {
      lualine_a = { "mode" },
      lualine_b = {
        "branch",
        {
          "diff",
          cond = function()
            return vim.o.columns >= 75
          end,
        },
      },
      lualine_c = {
        {
          function()
            local directory = vim.fn.fnamemodify(vim.fn.getcwd(0), ":t")
            return (directory:gsub("%%", "%%%%"))
          end,
          icon = { folder_icon, color = folder_highlight },
        },
        { "filetype", icon_only = true, padding = { left = 1, right = 0 } },
        { "filename", path = 1, padding = { left = 0, right = 1 } },
        {
          "diagnostics",
          sources = { "nvim_diagnostic" },
          symbols = { error = "E ", warn = "W ", info = "I ", hint = "H " },
          update_in_insert = true,
          cond = function()
            return vim.o.columns >= 90
          end,
        },
      },
      lualine_x = { "%S" },
      lualine_y = {
        { "encoding", cond = show_metadata },
        { "fileformat", icons_enabled = false, cond = show_metadata },
      },
      lualine_z = { "%l/%L:%v" },
    },
    inactive_sections = {},
  })

  autocmd("DirChanged", {
    callback = function()
      lualine.refresh({ place = { "statusline" } })
    end,
  })
end)

safely("now", function()
  local tabline = require("mini.tabline")

  tabline.setup({
    format = function(buf_id, label)
      local suffix = vim.bo[buf_id].modified and "[+] " or ""

      return " " .. tabline.default_format(buf_id, label) .. suffix .. " "
    end,
    tabpage_section = "right",
  })
end)

-- #############################
-- # Panels                    #
-- #############################

local function is_loclist(_, win)
  return vim.fn.getwininfo(win)[1].loclist == 1
end

local function is_trouble_mode(mode)
  return function(_, win)
    local trouble = vim.w[win].trouble
    return trouble and trouble.mode == mode
  end
end

load_plugins("later", "panels.nvim", function()
  require("panels").setup({
    panels = {
      ["grug-far"] = {
        title = "Search & Replace",
        position = "right",
        ft = "grug-far",
      },
      ["trouble.problems"] = {
        title = "Problems",
        position = "bottom",
        ft = "trouble",
        filter = is_trouble_mode("diagnostics"),
      },
      ["trouble.qflist"] = {
        title = "Quickfix",
        position = "bottom",
        ft = "trouble",
        filter = is_trouble_mode("qflist"),
      },
      ["trouble.loclist"] = {
        title = "Loclist",
        position = "bottom",
        ft = "trouble",
        filter = is_trouble_mode("loclist"),
      },
      help = {
        title = "Help",
        position = "bottom",
        ft = "help",
        size = 1 / 2,
        filter = function(buf)
          return vim.bo[buf].buftype == "help"
        end,
      },
      quickfix = {
        title = "Quickfix",
        position = "bottom",
        ft = "qf",
        filter = function(buf, win)
          return not is_loclist(buf, win)
        end,
      },
      loclist = {
        title = "Loclist",
        position = "bottom",
        ft = "qf",
        filter = is_loclist,
      },
      terminal = {
        title = "Terminal Buffer",
        position = "bottom",
        ft = "",
        filter = function(buf)
          return vim.bo[buf].buftype == "terminal" and vim.b[buf].terminal_job_pid ~= nil
        end,
      },
    },
  })
end)

-- #############################
-- # Refactoring               #
-- #############################

load_plugins("later", { "async.nvim", "refactoring.nvim" }, function()
  require("refactoring").setup()
end)
map("x", "<leader>rf", function()
  return require("refactoring").extract_func()
end, { expr = true, desc = "Extract function" })
map("x", "<leader>rF", function()
  return require("refactoring").extract_func_to_file()
end, { expr = true, desc = "Extract function to file" })
map("x", "<leader>rv", function()
  return require("refactoring").extract_var()
end, { expr = true, desc = "Extract variable" })
map({ "n", "x" }, "<leader>ri", function()
  return require("refactoring").inline_var()
end, { expr = true, desc = "Inline variable" })
map({ "n", "x" }, "<leader>rI", function()
  return require("refactoring").inline_func()
end, { expr = true, desc = "Inline function" })
map({ "n", "x" }, "<leader>rs", function()
  require("refactoring").select_refactor()
end, { desc = "Select refactor" })

-- #############################
-- # Snacks                    #
-- #############################

require("snacks").setup({
  bigfile = {},
  quickfile = {},
  image = { enabled = false },
  picker = {
    layout = {
      layout = {
        backdrop = 60,
      },
    },
    sources = {
      files = {
        hidden = true,
      },
      grep = {
        hidden = true,
        ignored = false,
      },
      scratch = {
        win = {
          input = {
            keys = {
              ["<c-n>"] = { "list_down", mode = { "i", "n" } },
            },
          },
        },
      },
      lsp_symbols = {
        filter = {
          default = {
            "Class",
            "Constant",
            "Constructor",
            "Enum",
            "EnumMember",
            "Field",
            "Function",
            "Interface",
            "Method",
            "Module",
            "Namespace",
            "Package",
            "Property",
            "Struct",
            "Trait",
            "TypeParameter",
            "Variable",
          },
        },
      },
    },
    actions = {
      trouble_open = function(picker)
        require("trouble.sources.snacks").open(picker)
      end,
    },
    win = {
      input = {
        keys = {
          ["<C-t>"] = { "trouble_open", mode = { "n", "i" } },
        },
      },
    },
  },
  input = {},
  notifier = {
    height = { min = 1, max = 0.4 },
  },
  scratch = {},
  statuscolumn = {},
})

map("n", "<leader>so", function()
  Snacks.scratch()
end, { desc = "Toggle scratch buffer" })
map("n", "<leader>S", function()
  Snacks.scratch.select()
end, { desc = "Select scratch buffer" })
map("n", "<leader>ff", function()
  Snacks.picker.smart()
end, { desc = "Find files" })
map("n", "<leader>fg", function()
  Snacks.picker.grep()
end, { desc = "Live grep" })
map("n", "<leader>fr", function()
  Snacks.picker.registers()
end, { desc = "Registers" })
map("n", "<leader>fu", function()
  Snacks.picker.undo()
end, { desc = "Undo history" })
map("n", "<leader>f:", function()
  Snacks.picker.command_history()
end, { desc = "Command history" })
map("n", "<leader>fq", "<cmd>silent vimgrep //gj % | Trouble qflist open focus=true<CR>", {
  desc = "Current search to Trouble",
})
map("n", "<leader>nh", function()
  Snacks.picker.notifications()
end, { desc = "Notification history" })

-- #############################
-- # Tiny Image                #
-- #############################

load_plugins("now", { "tiny-image.nvim" }, function()
  local tiny_image = require("tiny-image")
  tiny_image.setup()
  map("n", "<leader>ip", function()
    tiny_image.preview()
  end, { desc = "Toggle image preview" })
  map("n", "<leader>ih", tiny_image.hover, { desc = "Preview image at cursor" })
  map("n", "<leader>it", tiny_image.toggle_inline, { desc = "Toggle inline document images" })
  map("n", "<leader>io", function()
    tiny_image.open_external()
  end, { desc = "Open image in external viewer" })
  map("n", "<leader>id", function()
    tiny_image.diff()
  end, { desc = "Compare side-by-side images" })
  autocmd("PackChanged", {
    callback = function(ev)
      if ev.data.spec.name == "tiny-image.nvim" and (ev.data.kind == "install" or ev.data.kind == "update") then
        tiny_image.download()
      end
    end,
  })
end)

-- #############################
-- # Git                       #
-- #############################

load_plugins("event:UIEnter", { "codediff.nvim", "neogit" }, function()
  require("codediff").setup({
    diff = {
      compute_moves = true,
    },
    keymaps = {
      view = {
        next_file = "<Tab>",
        prev_file = "<S-Tab>",
      },
      explorer = {
        refresh = "<c-r>",
        stage_all = "S",
        unstage_all = "U",
        restore = "x",
      },
      conflict = {
        next_conflict = "<leader>gcn",
        prev_conflict = "<leader>gcp",
        accept_incoming = "<leader>gci",
        accept_current = "<leader>gcc",
        accept_both = "<leader>gcb",
        discard = "<leader>gcB",
        accept_all_incoming = "<leader>gcI",
        accept_all_current = "<leader>gcC",
        accept_all_both = "<leader>gcA",
        discard_all = "<leader>gcX",
        diffget_incoming = "2do",
        diffget_current = "3do",
      },
    },
  })
  require("neogit").setup({
    treesitter_diff_highlight = true,
    disable_insert_on_commit = true,
    process_spinner = true,
    graph_style = "kitty",
    signs = {
      hunk = { "", "" },
      item = { "", "" },
      section = { "", "" },
    },
    integrations = {
      codediff = true,
      diffview = false,
      snacks = false,
      mini_pick = false,
    },
    diff_viewer = "codediff",
    commit_editor = {
      staged_diff_split_kind = "vsplit",
      spell_check = false,
    },
  })
  -- Graph colors are a persisted log-popup option, separate from graph_style.
  require("neogit.lib.state").set({ "NeogitLogPopup", "color" }, true)
end)

map("n", "<leader>gg", function()
  require("neogit").open()
end, { desc = "Git status" })

load_plugins("later", "conflict.nvim", function()
  local conflict = require("conflict")

  conflict.setup({
    default_mappings = {
      current = false,
      incoming = false,
      both = false,
      base = false,
      none = false,
      next = false,
      prev = false,
    },
  })

  local git_map = function(keys, rhs, desc)
    map("n", "<leader>gc" .. keys, rhs, { desc = desc })
  end

  git_map("n", function()
    conflict.navigate("next")
  end, "Next conflict")
  git_map("p", function()
    conflict.navigate("prev")
  end, "Previous conflict")
  git_map("r", "<cmd>Conflict refresh<cr>", "Refresh conflicts")
  git_map("c", function()
    conflict.choose("current")
  end, "Accept current")
  git_map("i", function()
    conflict.choose("incoming")
  end, "Accept incoming")
  git_map("B", function()
    conflict.choose("both")
  end, "Accept both")
  git_map("b", function()
    conflict.choose("base")
  end, "Accept base")
  git_map("l", conflict.list, "Conflict files")
  git_map("Q", conflict.qflist, "Conflicts quickfix")
end)

load_plugins("later", "blame.nvim", function()
  require("blame").setup({
    blame_options = { "-w" },
    mappings = {
      commit_info = "K",
    },
  })
end)

map("n", "<leader>gb", "<cmd>BlameToggle<cr>", { desc = "Toggle git blame" })

-- #############################
-- # Treesitter                #
-- #############################

require("tiny-treesitter").setup({
  ensure_installed = {
    "bib",
    "c",
    "cpp",
    "css",
    "dockerfile",
    "go",
    "gomod",
    "gosum",
    "gotmpl",
    "gowork",
    "groovy",
    "haskell",
    "html",
    "java",
    "javascript",
    "json",
    "kotlin",
    "lua",
    "markdown",
    "nix",
    "latex",
    "python",
    "rust",
    "scss",
    "toml",
    "typescript",
    "tsx",
    "typst",
    "vue",
    "xml",
    "yaml",
    "zig",
    "bash",
    "diff",
    "gitcommit",
    "markdown_inline",
    "regex",
    "vim",
  },
  auto_install = true,
})

autocmd("FileType", {
  callback = function(event)
    local parser = vim.treesitter.language.get_lang(vim.bo[event.buf].filetype)
    if parser and vim.treesitter.language.add(parser) == true then
      vim.treesitter.start(event.buf, parser)
    end
  end,
})

load_plugins("later", "nvim-treesitter-context", function()
  require("treesitter-context").setup({
    max_lines = 4,
    mode = "topline",
    multiline_threshold = 4,
  })
end)

load_plugins("later", "nvim-treesitter-textobjects")

map({ "n", "x", "o" }, "[f", function()
  require("nvim-treesitter-textobjects.move").goto_previous_start("@function.outer")
end, { desc = "Previous function start" })
map({ "n", "x", "o" }, "]f", function()
  require("nvim-treesitter-textobjects.move").goto_next_start("@function.outer")
end, { desc = "Next function start" })
map({ "n", "x", "o" }, "[F", function()
  require("nvim-treesitter-textobjects.move").goto_previous_end("@function.outer")
end, { desc = "Previous function end" })
map({ "n", "x", "o" }, "]F", function()
  require("nvim-treesitter-textobjects.move").goto_next_end("@function.outer")
end, { desc = "Next function end" })
map({ "n", "x", "o" }, "[a", function()
  require("nvim-treesitter-textobjects.move").goto_previous_start("@parameter.inner")
end, { desc = "Previous parameter" })
map({ "n", "x", "o" }, "]a", function()
  require("nvim-treesitter-textobjects.move").goto_next_start("@parameter.inner")
end, { desc = "Next parameter" })
map("n", "(", function()
  require("nvim-treesitter-textobjects.swap").swap_previous("@parameter.inner")
end, { desc = "Swap previous parameter" })
map("n", ")", function()
  require("nvim-treesitter-textobjects.swap").swap_next("@parameter.inner")
end, { desc = "Swap next parameter" })
map("n", "gC", function()
  require("treesitter-context").go_to_context(vim.v.count1)
end, { desc = "Go to sticky context" })

load_plugins("later", "nvim-ts-autotag", function()
  require("nvim-ts-autotag").setup()
end)

-- #############################
-- # Trouble                   #
-- #############################

load_plugins("later", "trouble.nvim", function()
  require("trouble").setup()
end)

map("n", "<leader>xd", function()
  require("panels").open("trouble.problems", "Trouble diagnostics toggle filter.buf=0")
end, { desc = "Buffer diagnostics" })
map("n", "<leader>xD", function()
  require("panels").open("trouble.problems", "Trouble diagnostics toggle")
end, { desc = "Workspace diagnostics" })
map("n", "<leader>xl", function()
  require("panels").open("trouble.loclist", "Trouble loclist toggle")
end, { desc = "Loclist" })
map("n", "<leader>xq", function()
  require("panels").open("trouble.qflist", "Trouble qflist toggle")
end, { desc = "Quickfix" })

-- #############################
-- # Context Menu              #
-- #############################

local menu_ready = false

local function schedule_action(fn)
  return function()
    vim.schedule(fn)
  end
end

local function schedule_keys(keys, mode)
  return schedule_action(function()
    vim.api.nvim_feedkeys(vim.keycode(keys), mode or "m", false)
  end)
end

local function ensure_menu()
  if menu_ready then
    return
  end

  menu_ready = true
  vim.cmd.packadd("volt")
  vim.cmd.packadd("menu")
  -- Preserve colors/undefined.lua highlights instead of letting volt overwrite Ex* groups.
  package.loaded["volt.highlights"] = true

  -- Replace nvzone/menu's auto_close <LeftMouse> handler:
  -- 1. Mapping <LeftMouse> to Lua prevents volt's vim.on_key from seeing unmapped <LeftMouse>,
  --    so dispatch menu item clicks directly via volt.state without running `normal! <LeftMouse>`.
  -- 2. Skipping `normal! <LeftMouse>` prevents click-through onto the buffer underneath
  --    (which otherwise moves the cursor and closes hover/diagnostic floats).
  require("menu.mappings").auto_close = function()
    map("n", "<LeftMouse>", function()
      local state = require("menu.state")
      local menu_buf = state.bufids[1]
      if not menu_buf then
        pcall(vim.keymap.del, "n", "<LeftMouse>")
        return
      end

      local pos = vim.fn.getmousepos()
      local clicked_win = pos.winid
      local clicked_buf = clicked_win > 0
          and vim.api.nvim_win_is_valid(clicked_win)
          and vim.api.nvim_win_get_buf(clicked_win)
        or nil

      if clicked_buf and vim.bo[clicked_buf].filetype == "NvMenu" then
        local volt_state = require("volt.state")[clicked_buf]
        local row_clickables = volt_state and volt_state.clickables and volt_state.clickables[pos.line]
        if row_clickables then
          local col = pos.column - 1
          local hit
          for _, item in ipairs(row_clickables) do
            if item.col_start <= col and item.col_end >= col then
              hit = item
              break
            end
          end
          hit = hit or row_clickables[1]
          if hit and hit.actions then
            local action = type(hit.actions) == "table" and hit.actions.click or hit.actions
            if type(action) == "function" then
              action()
            elseif type(action) == "string" then
              vim.cmd(action)
            end
          end
        end
        if #state.bufids == 0 then
          pcall(vim.keymap.del, "n", "<LeftMouse>")
        end
        return
      end

      require("menu.utils").delete_old_menus()
      pcall(vim.keymap.del, "n", "<LeftMouse>")

      if clicked_win > 0 and vim.api.nvim_win_is_valid(clicked_win) then
        vim.schedule(function()
          if vim.api.nvim_win_is_valid(clicked_win) then
            vim.api.nvim_set_current_win(clicked_win)
            if pos.line > 0 and pos.column > 0 then
              pcall(vim.api.nvim_win_set_cursor, clicked_win, { pos.line, pos.column - 1 })
            end
          end
        end)
      end
    end)
  end

  autocmd("BufWipeout", {
    callback = function(event)
      if vim.bo[event.buf].filetype ~= "NvMenu" then
        return
      end

      vim.schedule(function()
        if #require("menu.state").bufids == 0 then
          vim.o.mousemoveevent = false
          pcall(vim.keymap.del, "n", "<LeftMouse>")
        end
      end)
    end,
  })
end

local function has_url_under_cursor()
  local word = vim.fn.expand("<cfile>")
  return type(word) == "string" and (word:match("^https?://") ~= nil or word:match("^www%.") ~= nil)
end

local function append_separator(items)
  if #items > 0 and items[#items].name ~= "separator" then
    table.insert(items, { name = "separator" })
  end
end

local function build_visual_menu(buf)
  local modifiable = vim.bo[buf].modifiable
  local items = {
    { name = "Copy", cmd = schedule_keys('gv"+y', "nx"), rtxt = "y" },
  }

  if not modifiable then
    return items
  end

  vim.list_extend(items, {
    { name = "Cut", cmd = schedule_keys('gv"+x', "nx"), rtxt = "x" },
    { name = "Paste", cmd = schedule_keys('gv"+P', "nx"), rtxt = "p" },
    { name = "separator" },
  })

  if #vim.lsp.get_clients({ bufnr = buf }) > 0 then
    table.insert(items, {
      name = "Code Action",
      cmd = schedule_keys("gv<leader>ca"),
      rtxt = "<leader>ca",
    })
  end

  vim.list_extend(items, {
    {
      name = "Format Selection",
      cmd = schedule_keys("gv<leader>cf"),
      rtxt = "<leader>cf",
    },
    {
      name = "Refactor",
      hl = "ExBlue",
      items = {
        { name = "Extract Function", cmd = schedule_keys("gv<leader>rf"), rtxt = "<leader>rf" },
        { name = "Extract Function to File", cmd = schedule_keys("gv<leader>rF"), rtxt = "<leader>rF" },
        { name = "Extract Variable", cmd = schedule_keys("gv<leader>rv"), rtxt = "<leader>rv" },
        { name = "Inline Variable", cmd = schedule_keys("gv<leader>ri"), rtxt = "<leader>ri" },
        { name = "Inline Function", cmd = schedule_keys("gv<leader>rI"), rtxt = "<leader>rI" },
      },
    },
  })

  return items
end

local function build_normal_menu(buf, line)
  local modifiable = vim.bo[buf].modifiable
  local items = {}

  if #vim.lsp.get_clients({ bufnr = buf }) > 0 then
    vim.list_extend(items, {
      { name = "Go to Definition", cmd = schedule_action(Snacks.picker.lsp_definitions), rtxt = "gd" },
      { name = "References", cmd = schedule_action(Snacks.picker.lsp_references), rtxt = "gr" },
      {
        name = "Go to",
        hl = "ExBlue",
        items = {
          { name = "Implementation", cmd = schedule_action(Snacks.picker.lsp_implementations), rtxt = "gi" },
          { name = "Type Definition", cmd = schedule_action(Snacks.picker.lsp_type_definitions), rtxt = "gy" },
          { name = "Declaration", cmd = schedule_action(Snacks.picker.lsp_declarations), rtxt = "gD" },
        },
      },
    })

    if modifiable then
      vim.list_extend(items, {
        { name = "separator" },
        {
          name = "Rename Symbol",
          cmd = schedule_action(vim.lsp.buf.rename),
          rtxt = "<leader>cr",
        },
        {
          name = "Code Action",
          cmd = schedule_action(function()
            require("code-action-menu").code_action()
          end),
          rtxt = "<leader>ca",
        },
      })
    end
  end

  local context_items = {}
  if line > 0 and #vim.diagnostic.get(buf, { lnum = line - 1 }) > 0 then
    table.insert(context_items, {
      name = "Line Diagnostics",
      cmd = schedule_action(function()
        vim.diagnostic.open_float({ scope = "line" })
      end),
      rtxt = "<leader>cd",
    })
  end

  if has_url_under_cursor() then
    table.insert(context_items, {
      name = "Open Link",
      cmd = schedule_keys("go"),
      rtxt = "go",
    })
  end

  if #context_items > 0 then
    append_separator(items)
    vim.list_extend(items, context_items)
  end

  if modifiable then
    append_separator(items)
    table.insert(items, { name = "Paste", cmd = schedule_keys('"+gP', "nx"), rtxt = "p" })
  end

  return items
end

local function open_context_menu(visual)
  ensure_menu()
  require("menu.utils").delete_old_menus()

  local pos = vim.fn.getmousepos()
  if pos.winid <= 0 or not vim.api.nvim_win_is_valid(pos.winid) then
    return
  end

  local buf
  if visual then
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    buf = vim.api.nvim_get_current_buf()
  else
    buf = vim.api.nvim_win_get_buf(pos.winid)
    if vim.bo[buf].buftype ~= "" and #vim.lsp.get_clients({ bufnr = buf }) == 0 then
      return
    end

    vim.api.nvim_set_current_win(pos.winid)
    if pos.line > 0 and pos.column > 0 then
      pcall(vim.api.nvim_win_set_cursor, pos.winid, { pos.line, pos.column - 1 })
    end
  end

  local items = visual and build_visual_menu(buf) or build_normal_menu(buf, pos.line)
  if #items == 0 then
    return
  end

  vim.o.mousemoveevent = true
  require("menu").open(items, { mouse = true })
end

map("n", "<RightMouse>", function()
  open_context_menu(false)
end, { desc = "Open context menu" })

map("x", "<RightMouse>", function()
  open_context_menu(true)
end, { desc = "Open visual context menu" })

if
  vim.env.HERDR_ENV == "1"
  and vim.env.HERDR_PANE_ID
  and vim.env.HERDR_PANE_ID ~= ""
  and vim.fn.executable("herdr") == 1
then
  local herdr_right_click_pane = false

  local function set_herdr_right_click(target, wait)
    local job = vim.system({ "herdr", "pane", "input", "--current", "--right-click", target })
    if wait then
      pcall(function()
        job:wait(500)
      end)
    end
  end

  autocmd({ "UIEnter", "VimResume" }, {
    callback = function()
      herdr_right_click_pane = true
      set_herdr_right_click("pane", false)
    end,
  })

  autocmd({ "VimLeave", "VimSuspend" }, {
    callback = function()
      if not herdr_right_click_pane then
        return
      end
      herdr_right_click_pane = false
      set_herdr_right_click("herdr", true)
    end,
  })
end

-- #############################
-- # Keymaps                   #
-- #############################

local map_multistep = require("mini.keymap").map_multistep

local multicursor_namespace = vim.api.nvim_create_namespace("nvim.multicursor")

-- Support using `.` to repeat macros.
-- ref: https://github.com/neovim/neovim/blob/9a29622/runtime/doc/repeat.txt#L100-L128
local last_edit ---@type vim.event.cmdatom.data?

autocmd("CmdAtom", {
  callback = function(event)
    local is_redo_or_undo = event.data.changed and (event.data.undoseq or 0) <= (vim.b[event.buf].maxseq or 0)
    vim.b[event.buf].maxseq = math.max(vim.b[event.buf].maxseq or 0, event.data.undoseq or 0)
    if event.data.changed and not is_redo_or_undo and event.data.lhs ~= "." then
      last_edit = event.data
    end
  end,
})

map("n", ".", function()
  -- Let builtin dot-repeat own the multicursor cascade; replaying this mapping
  -- at every cursor would enqueue the saved edit multiple times.
  if #vim.api.nvim_buf_get_extmarks(0, multicursor_namespace, 0, -1, { limit = 1 }) > 0 then
    vim.api.nvim_feedkeys(".", "n", false)
    return
  end

  vim.schedule(function()
    if last_edit then
      vim.api.nvim_feedkeys(last_edit.keys or last_edit.lhs, last_edit.keys and "n" or "m", false)
    end
  end)
end, { desc = "Repeat last edit" })

-- Remove builtin mappings that conflict with plugin/LSP behavior. When LSP is not
-- ready for references, `gr` otherwise opens the builtin key hint menu instead of
-- showing the expected "no references" feedback.
for mode, keys in pairs({
  n = { "gO", "gra", "gri", "grn", "grr", "grt", "grx", "<C-W>d", "<C-W><C-D>" },
  i = { "<C-S>" },
  v = { "<C-S>" },
  x = { "gra" },
}) do
  for _, lhs in ipairs(keys) do
    vim.keymap.del(mode, lhs)
  end
end

-- Search
map("n", "<Esc>", function()
  vim.cmd.nohlsearch()
  vim.api.nvim_buf_clear_namespace(0, multicursor_namespace, 0, -1)
end, { desc = "Clear search highlight or multicursors" })

local clear_commands = {
  "silent normal! <C-c>",
  "let v:hlsearch = 0",
  "diffupdate",
  ("call nvim_buf_clear_namespace(0, %d, 0, -1)"):format(multicursor_namespace),
  "silent normal! <C-l>",
}
map("n", "<C-c>", "<Cmd>" .. table.concat(clear_commands, "<CR><Cmd>") .. "<CR>", { desc = "Stop, clear, redraw" })

map({ "n", "x" }, "go", "gx", { desc = "Open filepath or URI under cursor", remap = true })

-- Macro recording
map("n", "<leader>m", "q", { desc = "Record macro" })
map("n", "q", function()
  return vim.fn.reg_recording() ~= "" and "q" or ""
end, { expr = true, desc = "Stop macro recording" })

-- Keep the built-in q commands for follow mode and command-line windows.
for _, keys in ipairs({ "q=", "q:", "q/", "q?" }) do
  map("n", keys, keys)
end

-- Editing
map({ "n", "x" }, "x", '"_x', { desc = "Delete without yanking" })
map({ "i", "c" }, "jj", "<Esc>", { desc = "Exit insert or command-line mode" })
map("i", "<C-z>", "<C-o>u", { desc = "Undo" })
map("i", "<C-y>", "<C-o><C-r>", { desc = "Redo" })
map_multistep("i", "<C-l>", { "minisnippets_next", "jump_after_close" })
map_multistep("i", "<C-h>", { "minisnippets_prev", "jump_before_open" })

-- Clipboard
map({ "c", "i" }, "<C-v>", "<C-r>+", { desc = "Paste from clipboard" })
map("n", "<leader>yi", "i<C-r>0<Esc>", { desc = "Insert yanked text at cursor" })

-- Line motions
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Move down display line", expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Move up display line", expr = true, silent = true })
map({ "n", "x", "o" }, "H", "^", { desc = "Move to first non-blank character" })
map({ "n", "x", "o" }, "L", "$", { desc = "Move to end of line" })

-- Prevent bare <Leader> from falling back to Normal-mode <space>, which moves
-- the cursor when no leader sequence is completed.
map({ "n", "x" }, "<leader>", "<Nop>", { desc = "Leader", silent = true })

-- Files
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Write file" })
map("n", "<leader>W", function()
  local prev = vim.b.disable_autoformat
  vim.b.disable_autoformat = true
  vim.cmd.write()
  vim.b.disable_autoformat = prev
end, { desc = "Write without formatting" })

-- UI
map("n", "<leader>lw", "<cmd>setlocal wrap!<CR>", { desc = "Toggle line wrap" })

-- Quit / close
map("n", "<leader>qb", function()
  Snacks.bufdelete()
end, { desc = "Quit buffer" })
-- workaround for not deleting all buffers
local function delete_twice(filter)
  Snacks.bufdelete(filter)
  Snacks.bufdelete(filter)
end
map("n", "<leader>q[", function()
  local current = vim.api.nvim_get_current_buf()
  delete_twice(function(buf)
    return buf < current
  end)
end, { desc = "Quit buffers to the left" })
map("n", "<leader>q]", function()
  local current = vim.api.nvim_get_current_buf()

  delete_twice(function(buf)
    return buf > current
  end)
end, { desc = "Quit buffers to the right" })
map("n", "<leader>qo", function()
  Snacks.bufdelete.other()
  Snacks.bufdelete.other()
end, { desc = "Quit other buffers" })
map("n", "<leader>qt", "<cmd>tabclose<CR>", { desc = "Quit tab" })
map("n", "<leader>qT", "<cmd>tabonly<CR>", { desc = "Quit other tabs" })
map("n", "<leader>qw", "<C-W>c", { desc = "Delete window", remap = true })

-- Tabs
map("n", "[t", "<cmd>tabprevious<CR>", { desc = "Previous tab" })
map("n", "]t", "<cmd>tabnext<CR>", { desc = "Next tab" })
map("n", "[T", "<cmd>tabfirst<CR>", { desc = "First tab" })
map("n", "]T", "<cmd>tablast<CR>", { desc = "Last tab" })

-- Line editing
map("n", "[<Space>", "O<Esc>", { desc = "Blank line above" })
map("n", "]<Space>", "o<Esc>", { desc = "Blank line below" })
map("n", "<leader>,", function()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""

  vim.api.nvim_buf_set_lines(0, row, row, false, { line })
  vim.api.nvim_win_set_cursor(0, { row + 1, math.min(col, #line) })
end, { desc = "Duplicate line" })
map("n", "gK", "i<CR><Esc>", { desc = "Split line at cursor" })

-- Window management
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

for key, direction in pairs({
  h = { "left", "left" },
  j = { "down", "lower" },
  k = { "up", "upper" },
  l = { "right", "right" },
}) do
  map({ "n", "t" }, "<C-" .. key .. ">", function()
    if vim.api.nvim_get_mode().mode:sub(1, 1) == "t" then
      vim.api.nvim_feedkeys(vim.keycode("<C-\\><C-n>"), "nx", false)
    end
    smart_splits["move_cursor_" .. direction[1]]()
  end, { desc = "Move to " .. direction[2] .. " window" })
end

for key, direction in pairs({
  Left = "left",
  Down = "down",
  Up = "up",
  Right = "right",
}) do
  map({ "n", "t" }, "<C-" .. key .. ">", smart_splits["resize_" .. direction], {
    desc = "Resize window " .. direction,
  })
end

map("n", "<leader>=", function()
  require("panels").equalize()
end, { desc = "Equalize windows" })

-- Navigation
map("i", "<A-h>", "<Left>", { desc = "Move left cursor" })
map("i", "<A-j>", "<Down>", { desc = "Move down cursor" })
map("i", "<A-k>", "<Up>", { desc = "Move up cursor" })
map("i", "<A-l>", "<Right>", { desc = "Move right cursor" })
map("c", "<A-h>", "<Left>", { desc = "Move left in command line" })
map("c", "<A-l>", "<Right>", { desc = "Move right in command line" })

-- Diagnostics
map("n", "<leader>cd", function()
  vim.diagnostic.open_float({ scope = "line" })
end, { desc = "Line diagnostics" })

-- Git
map("n", "<leader>gr", function()
  require("tiny-gitignore").refresh()
  vim.notify("Refreshed ignored files", vim.log.levels.INFO, { title = "Git Ignore" })
end, { desc = "Refresh ignored files" })

-- #############################
-- # Commands                  #
-- #############################

command("ToggleFormat", function(args)
  if args.bang then
    vim.g.disable_autoformat = not vim.g.disable_autoformat
    vim.notify("Global format-on-save: " .. (vim.g.disable_autoformat and "disabled" or "enabled"))

    return
  end

  vim.b.disable_autoformat = not vim.b.disable_autoformat
  vim.notify("Buffer format-on-save: " .. (vim.b.disable_autoformat and "disabled" or "enabled"))
end, { bang = true, desc = "Toggle format-on-save for buffer, or globally with !" })

command("TSReset", function()
  local bufnr = vim.api.nvim_get_current_buf()
  vim.treesitter.stop(bufnr)
  vim.defer_fn(function()
    vim.treesitter.start(bufnr)
    vim.notify("Treesitter reset for current buffer", vim.log.levels.INFO)
  end, 100)
end, { desc = "Reset treesitter for current buffer" })
