return {
  -- ==========================================
  -- 1. Nvim-Tree (Tus Iconos & Mapeos)
  -- ==========================================
  {
    "nvim-tree/nvim-tree.lua",
    opts = function(_, opts)
      -- Iconos personalizados para Git
      opts.renderer = {
        icons = {
          glyphs = {
            git = {
              unstaged = "󰄱",
              staged = "󰱒",
              unmerged = "",
              renamed = "➜",
              untracked = "★",
              deleted = "",
              ignored = "◌",
            },
          },
        },
      }

      -- Atajos de teclado personalizados para navegar
      local api = require "nvim-tree.api"
      local prev_on_attach = opts.on_attach
      opts.on_attach = function(bufnr)
        if prev_on_attach then
          prev_on_attach(bufnr)
        else
          api.config.mappings.default_on_attach(bufnr)
        end

        local function map(key, action, desc)
          vim.keymap.set("n", key, action, {
            desc = "nvim-tree: " .. desc,
            buffer = bufnr,
            noremap = true,
            silent = true,
            nowait = true,
          })
        end

        map("l", api.node.open.edit, "open")
        map("h", function()
          local node = api.tree.get_node_under_cursor()
          if node and node.type == "directory" and node.open then
            api.node.open.edit()
          else
            api.node.navigate.parent_close()
          end
        end, "close / parent")
      end

      return opts
    end,
  },

  -- ==========================================
  -- 2. Sincronizador de Archivos de Unity
  -- ==========================================
  {
    "apyra/nvim-unity-sync",
    lazy = false, -- Monitoriza en todo momento cambios de archivos .cs
    config = function()
      require("unity.plugin").setup()
    end,
  },

  -- ==========================================
  -- 3. Asegurar el Resaltado de C# y TypeScript (Treesitter)
  -- ==========================================
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      -- Añade de forma segura c_sharp y las variantes de TS/JS
      if type(opts.ensure_installed) == "table" then
        table.insert(opts.ensure_installed, "c_sharp")
        table.insert(opts.ensure_installed, "typescript")
        table.insert(opts.ensure_installed, "javascript")
        table.insert(opts.ensure_installed, "tsx")
      else
        opts.ensure_installed = { "c_sharp", "typescript", "javascript", "tsx" }
      end
    end,
  },

  -- ==========================================
  -- 4. Plugin de IA: Opencode.nvim
  -- ==========================================
  {
    "nickjvandyke/opencode.nvim",
    event = "VeryLazy",
    version = "*", -- Última versión estable
    dependencies = {
      {
        -- Integración recomendada con snacks.nvim
        "folke/snacks.nvim",
        optional = true,
        opts = {
          input = {}, -- Mejora ask()
          picker = { -- Mejora select()
            actions = {
              opencode_send = function(...)
                return require("opencode").snacks_picker_send(...)
              end,
            },
            win = {
              input = {
                keys = {
                  ["<a-a>"] = { "opencode_send", mode = { "n", "i" } },
                },
              },
            },
          },
        },
      },
    },
    config = function()
      ---@type opencode.Opts
      vim.g.opencode_opts = {
        -- Tu configuración de Opencode si tienes alguna
      }

      vim.o.autoread = true -- Requerido para opts.events.reload

      -- Atajos recomendados de Opencode
      vim.keymap.set({ "n", "x" }, "<C-a>", function()
        require("opencode").ask("@this: ", { submit = true })
      end, { desc = "Ask opencode…" })

      vim.keymap.set({ "n", "x" }, "<C-x>", function()
        require("opencode").select()
      end, { desc = "Execute opencode action…" })

      vim.keymap.set({ "n", "t" }, "<leader>.", function()
        require("opencode").toggle()
      end, { desc = "Toggle opencode" })

      vim.keymap.set({ "n", "x" }, "go", function()
        return require("opencode").operator "@this "
      end, { desc = "Add range to opencode", expr = true })

      vim.keymap.set("n", "goo", function()
        return require("opencode").operator "@this " .. "_"
      end, { desc = "Add line to opencode", expr = true })

      vim.keymap.set("n", "<S-C-u>", function()
        require("opencode").command "session.half.page.up"
      end, { desc = "Scroll opencode up" })

      vim.keymap.set("n", "<S-C-d>", function()
        require("opencode").command "session.half.page.down"
      end, { desc = "Scroll opencode down" })

      -- Re-mapeo para compensar el uso de <C-a> y <C-x> en Opencode
      vim.keymap.set("n", "+", "<C-a>", { desc = "Increment under cursor", noremap = true })
      vim.keymap.set("n", "-", "<C-x>", { desc = "Decrement under cursor", noremap = true })
    end,
  },
  {
    "mfussenegger/nvim-dap",
    event = "VeryLazy",
    dependencies = {
      "nvim-neotest/nvim-nio",
      { "rcarriga/nvim-dap-ui" },
      {
        "ownself/nvim-dap-unity",
        build = function()
          require("nvim-dap-unity").install()
        end,
      },
    },

    config = function()
      local dap = require "dap"
      local dapui = require "dapui"

      dapui.setup()

      -- 1. Configuración de Unity (C#)
      require("nvim-dap-unity").setup()

      -- 2. Adaptador nativo directo a Node (Por encima de WebSockets)
      dap.adapters["node-direct"] = {
        type = "executable",
        command = "node",
        -- Usamos el adaptador interno de nvim-dap que habla directamente con V8
        args = { vim.fn.stdpath "data" .. "/mason/packages/js-debug-adapter/js-debug/src/dapDebugServer.js" },
      }

      -- 3. Configuración del Attach para NestJS
      for _, language in ipairs { "typescript", "javascript", "typescriptreact" } do
        dap.configurations[language] = {
          {
            type = "node-direct",
            request = "attach",
            name = "Adjuntar a NestJS (Puerto 9229)",
            port = 9229, -- El puerto estándar del --debug de NestJS
            cwd = "${workspaceFolder}",
            sourceMaps = true,
            protocol = "inspector",
            restart = true,
            -- Mapeo de rutas para que localice los archivos .ts en lugar del /dist
            localRoot = "${workspaceFolder}",
            remoteRoot = "${workspaceFolder}",
          },
        }
      end

      -- 4. Eventos automáticos de la interfaz gráfica de DAP
      dap.listeners.after.event_initialized["dapui"] = function()
        dapui.open()
      end
      dap.listeners.after.event_terminated["dapui"] = function()
        dapui.close()
      end
      dap.listeners.after.event_exited["dapui"] = function()
        dapui.close()
      end

      -- 5. Mapeo de teclas de control global
      vim.keymap.set("n", "<F5>", dap.continue, { desc = "DAP: Iniciar/Continuar" })
      vim.keymap.set("n", "<F9>", dap.toggle_breakpoint, { desc = "DAP: Poner/Quitar Breakpoint" })
      vim.keymap.set("n", "<F10>", dap.step_over, { desc = "DAP: Siguiente Línea" })
      vim.keymap.set("n", "<F11>", dap.step_into, { desc = "DAP: Entrar en Función" })
      vim.keymap.set("n", "<F12>", dap.step_out, { desc = "DAP: Salir de Función" })
    end,
  },
}
