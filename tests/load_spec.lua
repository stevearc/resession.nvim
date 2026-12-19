-- These tests change cwd, so keep the test harness paths independent of it.
vim.opt.runtimepath:prepend(vim.fn.getcwd())
if vim.env.XDG_DATA_HOME then
  vim.env.XDG_DATA_HOME = vim.fn.fnamemodify(vim.env.XDG_DATA_HOME, ":p")
end

local resession = require("resession")
local util = require("resession.util")

describe("loading session directories", function()
  local root, session_dir, original_cwd, eventignore, shortmess

  local function mkdir(name)
    local path = root .. "/" .. name
    vim.fn.mkdir(path, "p")
    return path
  end

  local function edit(name)
    local path = root .. "/" .. name
    vim.fn.writefile({ name }, path)
    vim.cmd.edit({ args = { path } })
    return path
  end

  local function tab_buffer_name(tabnr)
    local tabpage = vim.api.nvim_list_tabpages()[tabnr]
    local win = vim.api.nvim_tabpage_get_win(tabpage)
    return vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
  end

  before_each(function()
    original_cwd = vim.fn.getcwd(-1, -1)
    eventignore = vim.o.eventignore
    shortmess = vim.o.shortmess
    root = vim.fn.tempname()
    vim.fn.mkdir(root, "p")
    root = vim.fn.resolve(root)
    session_dir = "test-load-" .. vim.fn.fnamemodify(root, ":t")
    resession.setup({ dir = session_dir })
  end)

  after_each(function()
    vim.o.eventignore = eventignore
    vim.o.shortmess = shortmess
    vim.cmd("tabonly!")
    vim.cmd.enew({ bang = true })
    vim.api.nvim_set_current_dir(original_cwd)
    vim.fn.delete(util.get_session_dir(session_dir), "rf")
    vim.fn.delete(root, "rf")
  end)

  it("keeps the current global directory when the saved one is gone", function()
    local removed = mkdir("old global")
    local fallback = mkdir("current global")
    local tab_cwd = mkdir("valid tab")
    vim.api.nvim_set_current_dir(removed)
    local first = edit("first.txt")
    vim.cmd.tabnew()
    local second = edit("second.txt")
    vim.cmd.tcd({ args = { tab_cwd } })
    resession.save("session", { notify = false })

    vim.api.nvim_set_current_dir(fallback)
    assert.equals(0, vim.fn.delete(removed, "d"))
    resession.load("session")

    assert.equals(fallback, vim.fn.getcwd(-1, -1))
    assert.equals(tab_cwd, vim.fn.getcwd(-1, 2))
    assert.equals(first, tab_buffer_name(1))
    assert.equals(second, tab_buffer_name(2))
  end)

  it("inherits the restored global directory when a saved tab directory is gone", function()
    local global_cwd = mkdir("saved global")
    local removed = mkdir("old tab")
    vim.api.nvim_set_current_dir(global_cwd)
    local first = edit("first.txt")
    vim.cmd.tcd({ args = { removed } })
    vim.cmd.tabnew()
    local second = edit("second.txt")
    resession.save("session", { notify = false })

    vim.api.nvim_set_current_dir(original_cwd)
    assert.equals(0, vim.fn.delete(removed, "d"))
    resession.load("session")

    assert.equals(global_cwd, vim.fn.getcwd(-1, -1))
    assert.equals(global_cwd, vim.fn.getcwd(-1, 1))
    assert.equals(first, tab_buffer_name(1))
    assert.equals(second, tab_buffer_name(2))
  end)

  it("loads a tab-scoped session even if its directory is gone", function()
    local fallback = mkdir("current global")
    local removed = mkdir("old tab")
    vim.api.nvim_set_current_dir(fallback)
    local first = edit("first.txt")
    vim.cmd.tabnew()
    local second = edit("second.txt")
    vim.cmd.tcd({ args = { removed } })
    resession.save_tab("session", { notify = false })

    vim.cmd.tabclose()
    assert.equals(0, vim.fn.delete(removed, "d"))
    resession.load("session")

    assert.equals(fallback, vim.fn.getcwd(-1, -1))
    assert.equals(fallback, vim.fn.getcwd(-1, 2))
    assert.equals(first, tab_buffer_name(1))
    assert.equals(second, tab_buffer_name(2))
  end)
end)
