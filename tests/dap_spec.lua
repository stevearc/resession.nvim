local dap_ext = require("resession.extensions.dap")

describe("dap extension", function()
  local orig_dap
  local orig_dap_bp
  local tmpfile

  before_each(function()
    orig_dap = package.loaded["dap"]
    orig_dap_bp = package.loaded["dap.breakpoints"]
    tmpfile = vim.fn.tempname()
    vim.fn.writefile({ "line 1", "line 2", "line 3" }, tmpfile)
  end)

  after_each(function()
    package.loaded["dap"] = orig_dap
    package.loaded["dap.breakpoints"] = orig_dap_bp
    if tmpfile then
      vim.fn.delete(tmpfile)
    end
  end)

  it("saves and restores condition, hitCondition, and logMessage breakpoints", function()
    local bufnr = vim.fn.bufadd(tmpfile)
    vim.fn.bufload(bufnr)

    local calls = {}
    package.loaded["dap.breakpoints"] = {
      get = function()
        return {
          [bufnr] = {
            {
              buf = bufnr,
              line = 2,
              condition = "x > 0",
              hitCondition = "3",
              logMessage = "value is {x}",
            },
          },
        }
      end,
    }
    package.loaded["dap"] = {
      set_breakpoint = function(condition, hit_condition, log_message)
        table.insert(calls, {
          line = vim.api.nvim_win_get_cursor(0)[1],
          condition = condition,
          hit_condition = hit_condition,
          log_message = log_message,
        })
      end,
    }

    local saved = dap_ext.on_save()
    assert.is_not_nil(saved)
    assert.equals(1, #saved.breakpoints)

    dap_ext.on_post_load(saved)
    assert.are.same({
      {
        line = 2,
        condition = "x > 0",
        hit_condition = "3",
        log_message = "value is {x}",
      },
    }, calls)
  end)
end)
