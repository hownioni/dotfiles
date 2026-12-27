return {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    lazy = false,
    keys = {
        { "<leader>o-", "<cmd>Oil<cr>", desc = "browse current folder" },
    },
    opts = {
        columns = { "icon", "permissions", "size", "mtime" },
        view_options = { show_hidden = true },
    },
}
