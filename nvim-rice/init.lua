-- Rice Neovim (NVIM_APPNAME=nvim-rice, only set inside the Hyprland session).
-- Your regular ~/.config/nvim is not touched.

vim.g.mapleader = " "
local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.termguicolors = true
o.signcolumn = "yes"
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.splitright = true
o.splitbelow = true
o.scrolloff = 6
o.updatetime = 250
o.clipboard = "unnamedplus"
o.showmode = false

-- Bootstrap lazy.nvim (cloned on first start).
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- colour scheme follows the rice (Super+T writes ~/.local/state/rice/theme)
  { "catppuccin/nvim", name = "catppuccin", lazy = true,
    opts = { flavour = "mocha", transparent_background = true,
             integrations = { neotree = true, gitsigns = true, which_key = true, treesitter = true } } },
  { "rose-pine/neovim", name = "rose-pine", lazy = true, opts = { variant = "moon", styles = { transparency = true } } },
  { "folke/tokyonight.nvim", lazy = true, opts = { style = "storm", transparent = true } },
  { "rebelot/kanagawa.nvim", lazy = true, opts = { theme = "dragon", background = { dark = "dragon" }, transparent = true } },
  { "sainnhe/everforest", lazy = true },
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons", "MunifTanjim/nui.nvim" },
    keys = { { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "File tree" } },
    opts = { window = { width = 30 }, filesystem = { follow_current_file = { enabled = true } } },
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = {
      options = {
        theme = "auto",
        globalstatus = true,
        section_separators = { left = "", right = "" },
        component_separators = "",
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch", "diff" },
        lualine_c = { { "filename", path = 1 } },
        lualine_x = { "diagnostics", "filetype" },
        lualine_y = { "encoding" },
        lualine_z = { "location" },
      },
    },
  },
  { "lewis6991/gitsigns.nvim", opts = {} },
  { "lukas-reineke/indent-blankline.nvim", main = "ibl", opts = { scope = { enabled = true } } },
  { "folke/which-key.nvim", event = "VeryLazy", opts = { preset = "modern" } },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",
    main = "nvim-treesitter.configs",
    opts = {
      ensure_installed = { "lua", "bash", "json", "qmljs", "markdown", "vim", "vimdoc" },
      highlight = { enable = true },
    },
  },
}, { install = { colorscheme = { "habamax" } }, ui = { border = "rounded" } })

do
  local f = io.open(vim.fn.expand("~/.local/state/rice/theme"))
  local name = f and f:read("l") or "catppuccin"
  if f then f:close() end
  if name == "everforest" then vim.g.everforest_transparent_background = 1 end
  local scheme = ({ catppuccin = "catppuccin", rosepine = "rose-pine", tokyonight = "tokyonight-storm",
                    kanagawa = "kanagawa-dragon", everforest = "everforest" })[name] or "catppuccin"
  if not pcall(vim.cmd.colorscheme, scheme) then pcall(vim.cmd.colorscheme, "catppuccin") end
end

local map = vim.keymap.set
map("n", "<leader>w", "<cmd>w<cr>", { desc = "Save" })
map("n", "<leader>q", "<cmd>q<cr>", { desc = "Quit" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>")
