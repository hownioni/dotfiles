return {
    "folke/snacks.nvim",
    keys = {
        {
            "<leader>pp",
            function()
                Snacks.picker.projects({
                    dev = { "~/repos", "~/codino" },
                    max_depth = 4,
                    patterns = { ".git" },
                    confirm = function(picker, item)
                        picker:close()
                        if item then
                            vim.fn.chdir(item.file)
                            vim.schedule(function()
                                require("telescope.builtin").find_files({ cwd = item.file })
                            end)
                        end
                    end,
                })
            end,
            desc = "switch project",
        },
    },
}
