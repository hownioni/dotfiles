-- Neo-tree is a Neovim plugin to browse the file system
-- https://github.com/nvim-neo-tree/neo-tree.nvim

return {
    "nvim-neo-tree/neo-tree.nvim",
    version = "*",
    dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-tree/nvim-web-devicons", -- not strictly required, but recommended
        "MunifTanjim/nui.nvim",
        "folke/snacks.nvim",
    },
    lazy = false,
    keys = {
        { "<C-n>", ":Neotree reveal<CR>", desc = "NeoTree reveal", silent = true },
        { "<leader>op", "<cmd>Neotree toggle<cr>", desc = "project sidebar" },
        { "<leader>oP", "<cmd>Neotree reveal<cr>", desc = "find file in sidebar" },
    },
    ---@module "neo-tree"
    ---@type neotree.Config?
    opts = {
        window = {
            mappings = {
                ["P"] = {
                    "toggle_preview",
                    config = {
                        use_snacks_image = true,
                    },
                },
                ["l"] = "focus_preview",
                ["<C-b>"] = { "scroll_preview", config = { direction = 10 } },
                ["<C-f>"] = { "scroll_preview", config = { direction = -10 } },
            },
        },
        filesystem = {
            hijack_netrw_behavior = "disabled",
            window = {
                mappings = {
                    ["<C-n>"] = "close_window",
                },
            },
        },
    },
}
