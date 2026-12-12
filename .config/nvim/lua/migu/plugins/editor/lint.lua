return {
    "mfussenegger/nvim-lint",
    event = { "BufReadPre", "BufNewFile" },
    keys = {
        {
            "grl",
            function()
                require("lint").try_lint()
            end,
            desc = "lint buffer",
        },
    },
    config = function()
        local lint = require("lint")

        lint.linters_by_ft = {
            bash = { "shellcheck" },
            sh = { "shellcheck" },
            make = { "checkmake" },
            -- Diagnostics only (rumdl LSP is off: marksman owns links); uses
            -- the same .rumdl.toml / ~/.config/rumdl/rumdl.toml as conform.
            markdown = { "rumdl" },
        }

        -- rumdl (0.4.x) prints --output json on stdout; nvim-lint reads stderr.
        lint.linters.rumdl.stream = "stdout"

        lint.linters.shellcheck.args = {
            "-x",
            "--format",
            "json1",
            "-",
        }

        -- Create autocommand which carries out the actual linting
        -- on the specified events.
        vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
            group = vim.api.nvim_create_augroup("lint", { clear = true }),
            callback = function()
                -- Only run the linter in buffers that you can modify in order to
                -- avoid superfluous noise, notably within the handy LSP pop-ups that
                -- describe the hovered symbol using Markdown.
                if vim.bo.modifiable then
                    lint.try_lint()
                end
            end,
        })
    end,
}
