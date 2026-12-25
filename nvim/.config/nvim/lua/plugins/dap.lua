-- Debugging: nvim-dap + dap-ui. Rust/C/C++ via codelldb (Mason).
-- F5 start/continue, F10 over, F11 into, F12 out, <leader>db breakpoint.
-- The UI opens when a session starts and closes when it ends.
-- More languages later: add their adapter here (debugpy, delve, js-debug).

-- build with cargo and let the user pick the binary (or test binary) to debug
local function cargo_executable(test)
  return function()
    local dap = require("dap")
    return coroutine.create(function(co)
      local root = vim.fs.root(0, "Cargo.toml") or vim.fn.getcwd()
      local cmd = test and { "cargo", "test", "--no-run", "--message-format=json" }
        or { "cargo", "build", "--message-format=json" }
      vim.notify(table.concat(cmd, " ", 1, test and 3 or 2) .. " ...")
      vim.system(cmd, { cwd = root, text = true }, function(out)
        vim.schedule(function()
          if out.code ~= 0 then
            vim.notify("cargo failed:\n" .. (out.stderr or ""), vim.log.levels.ERROR)
            return coroutine.resume(co, dap.ABORT)
          end
          local exes = {}
          for line in out.stdout:gmatch("[^\n]+") do
            local ok, msg = pcall(vim.json.decode, line)
            if ok and msg.reason == "compiler-artifact" and type(msg.executable) == "string"
              and (not test or msg.profile.test) then
              table.insert(exes, msg.executable)
            end
          end
          if #exes == 0 then
            vim.notify("No executable built", vim.log.levels.WARN)
            return coroutine.resume(co, dap.ABORT)
          elseif #exes == 1 then
            return coroutine.resume(co, exes[1])
          end
          vim.ui.select(exes, {
            prompt = "Debug which binary?",
            format_item = function(p) return vim.fn.fnamemodify(p, ":t") end,
          }, function(choice) coroutine.resume(co, choice or dap.ABORT) end)
        end)
      end)
    end)
  end
end

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      { "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
      "theHamsta/nvim-dap-virtual-text", -- variable values inline while stepping
      "mason-org/mason.nvim", -- codelldb on PATH
    },
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "Debug: start / continue" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
      { "<F12>", function() require("dap").step_out() end, desc = "Debug: step out" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Start / continue" },
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
      {
        "<leader>dB",
        function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end,
        desc = "Conditional breakpoint",
      },
      { "<leader>dC", function() require("dap").run_to_cursor() end, desc = "Run to cursor" },
      { "<leader>dl", function() require("dap").run_last() end, desc = "Run last" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "Terminate" },
      { "<leader>dr", function() require("dap").repl.toggle() end, desc = "REPL" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle debug UI" },
      { "<leader>de", function() require("dapui").eval() end, mode = { "n", "x" }, desc = "Eval expression" },
    },
    config = function()
      local dap, dapui = require("dap"), require("dapui")
      dapui.setup()
      require("nvim-dap-virtual-text").setup({})

      dap.listeners.after.event_initialized.dapui = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui = function() dapui.close() end
      dap.listeners.before.event_exited.dapui = function() dapui.close() end

      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })

      dap.adapters.codelldb = { type = "executable", command = "codelldb" }

      dap.configurations.rust = {
        {
          name = "Debug binary (cargo build)",
          type = "codelldb",
          request = "launch",
          program = cargo_executable(false),
          args = function()
            local a = vim.fn.input("Args: ")
            return a == "" and {} or vim.split(a, " ", { trimempty = true })
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
          sourceLanguages = { "rust" }, -- pretty-print Vec, String, Option ...
        },
        {
          name = "Debug tests (cargo test)",
          type = "codelldb",
          request = "launch",
          program = cargo_executable(true),
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
          sourceLanguages = { "rust" },
        },
      }
      local c_cfg = {
        {
          name = "Debug executable",
          type = "codelldb",
          request = "launch",
          program = function() return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file") end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
      }
      dap.configurations.c = c_cfg
      dap.configurations.cpp = c_cfg
    end,
  },
}
