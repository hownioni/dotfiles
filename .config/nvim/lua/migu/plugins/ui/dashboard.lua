return {
    "folke/snacks.nvim",
    opts = {
        dashboard = {
            preset = {
                keys = {
                    {
                        icon = " ",
                        key = "f",
                        desc = "Find file",
                        action = ":Telescope find_files hidden=true no_ignore=true",
                    },
                    { icon = " ", key = "t", desc = "Find text", action = ":Telescope live_grep" },
                    { icon = " ", key = "n", desc = "New file", action = ":ene | startinsert" },
                    { icon = " ", key = "p", desc = "Projects", action = "<leader>pp" },
                    { icon = " ", key = "c", desc = "Settings", action = ":cd ~/.config/nvim | Oil ." },
                    { icon = "󱗼 ", key = "d", desc = "Dotfiles", action = ":cd ~/.config | Oil ." },
                    {
                        icon = "󰄔 ",
                        key = "h",
                        desc = "Hledger",
                        action = ":cd ~/Documents/cuentas | exe 'edit +$' strftime('%Y.journal')",
                    },
                    { icon = "󰿅 ", key = "q", desc = "Quit", action = ":qa" },
                },
            },
            sections = {
                { section = "header" },
                { section = "keys", padding = 1 },
                {
                    title = "Recent files",
                    section = "recent_files",
                    indent = 2,
                    padding = 1,
                    filter = function(file)
                        return not file:find("/.git/", 1, true)
                    end,
                },
                {
                    title = "Projects",
                    section = "projects",
                    indent = 2,
                    padding = 1,
                    action = function(dir)
                        vim.fn.chdir(dir)
                        require("telescope.builtin").find_files({ cwd = dir })
                    end,
                },
                { section = "startup" },
            },
        },
    },
}
