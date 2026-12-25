return {
  {
    "mfussenegger/nvim-dap",
    event = "VeryLazy",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "rcarriga/nvim-dap-ui",
      -- Shows variable values next to the code while stopped
      { "theHamsta/nvim-dap-virtual-text", opts = {} },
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
      local utils = require "dap.utils"
      local mason = vim.fn.stdpath "data" .. "/mason/packages/"

      dapui.setup()

      -- Node / NestJS. js-debug is a TCP server, so nvim-dap starts it and connects.
      dap.adapters["pwa-node"] = {
        type = "server",
        host = "localhost",
        port = "${port}",
        executable = {
          command = "node",
          args = { mason .. "js-debug-adapter/js-debug/src/dapDebugServer.js", "${port}" },
        },
      }

      for _, language in ipairs { "javascript", "javascriptreact", "typescript", "typescriptreact" } do
        dap.configurations[language] = {
          {
            type = "pwa-node",
            request = "attach",
            name = "Adjuntar a NestJS (Puerto 9229)",
            port = 9229,
            address = "127.0.0.1", -- Node listens on IPv4; "localhost" may resolve to ::1
            cwd = "${workspaceFolder}",
            restart = true, -- reconnect when nest --watch restarts
            skipFiles = { "<node_internals>/**" },
          },
          {
            type = "pwa-node",
            request = "attach",
            name = "Adjuntar a un proceso Node",
            address = "127.0.0.1",
            processId = function()
              return utils.pick_process { filter = "node" }
            end,
            cwd = "${workspaceFolder}",
            skipFiles = { "<node_internals>/**" },
          },
          {
            type = "pwa-node",
            request = "launch",
            name = "Ejecutar archivo actual",
            program = "${file}",
            cwd = "${workspaceFolder}",
            console = "integratedTerminal",
            skipFiles = { "<node_internals>/**" },
          },
        }
      end

      -- Unity (C#)
      require("nvim-dap-unity").setup()

      -- .NET (netcoredbg from mason)
      dap.adapters.coreclr = {
        type = "executable",
        command = mason .. "netcoredbg/netcoredbg",
        args = { "--interpreter=vscode" },
      }

      dap.configurations.cs = vim.list_extend(dap.configurations.cs or {}, {
        {
          type = "coreclr",
          request = "launch",
          name = ".NET: ejecutar DLL (compila antes)",
          program = function()
            return utils.pick_file {
              executables = false,
              filter = "/bin/Debug/.*%.dll$",
            }
          end,
          cwd = "${workspaceFolder}",
        },
        {
          type = "coreclr",
          request = "attach",
          name = ".NET: adjuntar a proceso",
          processId = function()
            return utils.pick_process { filter = "dotnet" }
          end,
        },
      })

      -- Open and close the panels with the debug session
      dap.listeners.after.event_initialized["dapui"] = function()
        dapui.open()
      end
      dap.listeners.after.event_terminated["dapui"] = function()
        dapui.close()
      end
      dap.listeners.after.event_exited["dapui"] = function()
        dapui.close()
      end

      local function map(key, action, desc, mode)
        vim.keymap.set(mode or "n", key, action, { desc = "DAP: " .. desc })
      end

      map("<F5>", dap.continue, "Iniciar/Continuar")
      map("<F9>", dap.toggle_breakpoint, "Poner/Quitar Breakpoint")
      map("<F10>", dap.step_over, "Siguiente Línea")
      map("<F11>", dap.step_into, "Entrar en Función")
      map("<F12>", dap.step_out, "Salir de Función")

      map("<leader>db", dap.toggle_breakpoint, "Breakpoint")
      map("<leader>dB", function()
        vim.ui.input({ prompt = "Condición: " }, function(condition)
          if condition and condition ~= "" then
            dap.set_breakpoint(condition)
          end
        end)
      end, "Breakpoint condicional")
      map("<leader>dp", function()
        vim.ui.input({ prompt = "Mensaje de log: " }, function(message)
          if message and message ~= "" then
            dap.set_breakpoint(nil, nil, message)
          end
        end)
      end, "Logpoint")
      map("<leader>de", dapui.eval, "Evaluar bajo el cursor", { "n", "x" })
      map("<leader>dc", dap.run_to_cursor, "Ejecutar hasta el cursor")
      map("<leader>dl", dap.run_last, "Repetir última sesión")
      map("<leader>dt", dap.terminate, "Terminar")
      map("<leader>du", dapui.toggle, "Mostrar/Ocultar paneles")
    end,
  },
}
