local M = {}

local map = vim.keymap.set
local autocmd = vim.api.nvim_create_autocmd

local function plugin_path(name)
  return vim.pack.get({ name }, { info = false })[1].path
end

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

local tsc_version_cache = {}

local function get_tsc_version(bin)
  local exe = vim.fn.exepath(bin)
  if exe == "" then
    return nil
  end

  if tsc_version_cache[exe] == nil then
    local out = vim.system({ exe, "--version" }, { text = true }):wait()
    local version = out.code == 0 and vim.version.parse(out.stdout or "") or nil
    tsc_version_cache[exe] = version or false
  end

  return tsc_version_cache[exe] or nil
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
    return vim.fn.executable(local_tsc) == 1 and local_tsc or "tsc", version
  end

  for _, bin in ipairs({ "tsc", "tsgo" }) do
    local version = get_tsc_version(bin)
    if version and version.major >= 7 then
      return bin, version
    end
  end
end

local tsc_content_mapper_ft_ext = {
  svelte = ".svelte",
  vue = ".vue",
}

local tsc_mapped_exts_cache = {}

local function file_mtime(path)
  local stat = vim.uv.fs_stat(path)
  return stat and stat.mtime and stat.mtime.sec or 0
end

local function is_mapped_exts_cache_fresh(cached)
  for path, mtime in pairs(cached.mtimes) do
    if file_mtime(path) ~= mtime then
      return false
    end
  end
  return true
end

local function collect_tsc_mapped_exts(bin, config_path, exts, mtimes)
  local real = vim.uv.fs_realpath(config_path) or config_path
  if mtimes[real] ~= nil then
    return
  end
  mtimes[real] = file_mtime(real)

  local out = vim.system({ bin, "--project", real, "--showConfig" }, { text = true }):wait()
  if out.code ~= 0 then
    return
  end

  local ok, cfg = pcall(vim.json.decode, out.stdout or "")
  if not (ok and type(cfg) == "table") then
    return
  end

  for _, file in ipairs(cfg.files or {}) do
    local ext = file:match("%.[^./\\]+$")
    if ext then
      exts[ext] = true
    end
  end

  local dir = vim.fs.dirname(real)
  for _, ref in ipairs(cfg.references or {}) do
    if type(ref) == "table" and type(ref.path) == "string" then
      local ref_path = vim.fs.normalize(vim.fs.joinpath(dir, ref.path))
      local stat = vim.uv.fs_stat(ref_path)
      if stat and stat.type == "directory" then
        ref_path = vim.fs.joinpath(ref_path, "tsconfig.json")
      end
      collect_tsc_mapped_exts(bin, ref_path, exts, mtimes)
    end
  end
end

local function tsc_maps_filetype(bufnr, root, ft)
  local ext = tsc_content_mapper_ft_ext[ft]
  if not ext then
    return true
  end

  local bin, version = resolve_tsc_7(root)
  if not (bin and vim.fn.executable(bin) == 1 and version and vim.version.ge(version, { 7, 1, 0 })) then
    return false
  end

  local tsconfig_dir = vim.fs.root(bufnr, { "tsconfig.json", "jsconfig.json" })
  if not tsconfig_dir then
    return false
  end

  local config_path = vim.fs.joinpath(tsconfig_dir, "tsconfig.json")
  if not vim.uv.fs_stat(config_path) then
    config_path = vim.fs.joinpath(tsconfig_dir, "jsconfig.json")
  end

  local cache_key = bin .. "\0" .. config_path
  local cached = tsc_mapped_exts_cache[cache_key]
  if not cached or not is_mapped_exts_cache_fresh(cached) then
    local exts = {}
    local mtimes = {}
    collect_tsc_mapped_exts(bin, config_path, exts, mtimes)
    cached = { exts = exts, mtimes = mtimes }
    tsc_mapped_exts_cache[cache_key] = cached
  end

  return cached.exts[ext] == true
end

local base_ts_root_dir

local function ts_root_dir(want_ts7)
  base_ts_root_dir = base_ts_root_dir or vim.lsp.config.vtsls.root_dir

  return function(bufnr, on_dir)
    base_ts_root_dir(bufnr, function(root)
      if want_ts7 then
        if resolve_tsc_7(root) ~= nil and tsc_maps_filetype(bufnr, root, vim.bo[bufnr].filetype) then
          on_dir(root)
        end
      elseif resolve_tsc_7(root) == nil then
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
  svelte = function()
    local default_root_dir = vim.lsp.config.svelte.root_dir
    return {
      root_dir = function(bufnr, on_dir)
        default_root_dir(bufnr, function(root)
          if not tsc_maps_filetype(bufnr, root, "svelte") then
            on_dir(root)
          end
        end)
      end,
    }
  end,
  vue_ls = function()
    base_ts_root_dir = base_ts_root_dir or vim.lsp.config.vtsls.root_dir
    return {
      root_dir = function(bufnr, on_dir)
        local pkg_root = vim.fs.root(bufnr, { "package.json" })
        if not pkg_root then
          return
        end
        base_ts_root_dir(bufnr, function(ts_root)
          if resolve_tsc_7(ts_root) == nil then
            on_dir(pkg_root)
          end
        end)
      end,
    }
  end,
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
      filetypes = {
        "javascript",
        "javascriptreact",
        "javascript.jsx",
        "typescript",
        "typescriptreact",
        "typescript.tsx",
        "svelte",
        "vue",
      },
      init_options = {
        runExternalCode = true,
      },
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

function M.setup(load_plugins)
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
end

return M
