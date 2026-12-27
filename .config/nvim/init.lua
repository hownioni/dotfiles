-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
-- Set space as leader key
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true }) -- Makes space do nothing

vim.g.have_nerd_font = true
vim.g.c_syntax_for_h = 1

vim.opt.fileencodings = "ucs-bom,utf-8,cp932,shift-jis,default"

require("vim._core.ui2").enable({})

require("migu.options")
require("migu.keymaps")
require("migu.lazy")

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99

vim.cmd.colorscheme("dms")
