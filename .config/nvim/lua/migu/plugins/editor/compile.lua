return {
    "ej-shafran/compile-mode.nvim",
    version = "^5.0.0",
    keys = {
        { "<leader>cc", "<cmd>Compile<cr>", desc = "compile" },
        { "<leader>cr", "<cmd>Recompile<cr>", desc = "recompile" },
    },
    dependencies = {
        "nvim-lua/plenary.nvim",
        { "m00qek/baleia.nvim", tag = "v1.3.0", submodules = false },
    },
    config = function()
        local date = os.date("%Y%m%d")

        ---@module "compile-mode"
        ---@type CompileModeOpts
        vim.g.compile_mode = {
            default_command = {
                python = "python %",
                lua = "lua %",
                javascript = "bun %",
                typescript = "bun %",
                c = "gcc -o %:r % && ./%:r",
                cpp = "g++ -std=c++23 -o %:r % && ./%:r",
                java = "javac % && java %:r",
                go = "go run %",
                markdown = "pandoc % --metadata-file opciones.yaml -so "
                    .. date
                    .. "_%:r.pdf && zathura --fork  > /dev/null 2>&1 "
                    .. date
                    .. "_%:r.pdf",
            },
            ansi_color = { kind = "render", baleia_options = {} },
            bang_expansion = true,
            focus_compilation_buffer = true,
        }

        vim.api.nvim_create_autocmd("FileType", {
            pattern = "compilation",
            callback = function(args)
                local buf = args.buf
                pcall(vim.keymap.del, "n", "q", { buf = buf })
                vim.keymap.set("n", "<C-g>q", "<cmd>QuickfixErrors<cr>", { buf = buf, silent = true })
                vim.keymap.set("n", "<C-q>", "<cmd>CompileCloseBuffer<cr>", { buf = buf, silent = true })
            end,
        })
    end,
}
