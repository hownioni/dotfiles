return {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
        delay = 300,
        icons = {
            mappings = true,
        },
        spec = {
            { "<leader>b", group = "Buffers" },
            { "<leader>c", group = "Code" },
            { "<leader>f", group = "Files" },
            { "<leader>g", group = "Git", mode = { "n", "v" } },
            { "<leader>gh", group = "Hunk" },
            { "<leader>h", group = "Help" },
            { "<leader>o", group = "Open" },
            { "<leader>p", group = "Project" },
            { "<leader>q", group = "Quit" },
            { "<leader>s", group = "Search" },
            { "<leader>t", group = "Toggle" },
            { "<leader>w", proxy = "<c-w>", group = "Windows" },
            { "<leader>x", group = "Lists" },
            { "<leader>?", group = "Help" },
            { "<leader><tab>", group = "Tabs" },
        },
    },
}
