return {
    { -- Adds git related signs to the gutter, as well as utilities for managing changes
        "lewis6991/gitsigns.nvim",
        lazy = false,
        opts = {
            signs = {
                add = { text = "+" },
                change = { text = "~" },
                delete = { text = "_" },
                topdelete = { text = "‾" },
                changedelete = { text = "~" },
            },
            on_attach = function(bufnr)
                local gitsigns = require("gitsigns")

                local function map(mode, l, r, opts)
                    opts = opts or {}
                    opts.buf = bufnr
                    vim.keymap.set(mode, l, r, opts)
                end

                -- Navigation
                map("n", "]c", function()
                    if vim.wo.diff then
                        vim.cmd.normal({ "]c", bang = true })
                    else
                        gitsigns.nav_hunk("next")
                    end
                end, { desc = "next git [c]hange" })

                map("n", "[c", function()
                    if vim.wo.diff then
                        vim.cmd.normal({ "[c", bang = true })
                    else
                        gitsigns.nav_hunk("prev")
                    end
                end, { desc = "prev git [c]hange" })

                -- Actions
                -- visual mode
                map("v", "<leader>gs", function()
                    gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
                end, { desc = "git stage hunk" })
                map("v", "<leader>gr", function()
                    gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
                end, { desc = "git reset hunk" })
                -- normal mode
                map("n", "<leader>gR", gitsigns.reset_buffer, { desc = "git revert file" })
                map("n", "<leader>ghp", gitsigns.preview_hunk, { desc = "git preview hunk" })
                map("n", "<leader>ghb", gitsigns.blame_line, { desc = "git blame line" })
                map("n", "<leader>ghd", gitsigns.diffthis, { desc = "git diff against index" })
                map("n", "<leader>ghD", function()
                    gitsigns.diffthis("@")
                end, { desc = "git diff against last commit" })
                map("n", "<leader>gs", gitsigns.stage_hunk, { desc = "git stage hunk" })
                map("n", "<leader>gr", gitsigns.reset_hunk, { desc = "git revert hunk" })
                map("n", "<leader>gS", gitsigns.stage_buffer, { desc = "git stage file" })
                map("n", "<leader>gB", gitsigns.blame, { desc = "git blame" })
                map("n", "<leader>g]", function()
                    gitsigns.nav_hunk("next")
                end, { desc = "next git hunk" })
                map("n", "<leader>g[", function()
                    gitsigns.nav_hunk("prev")
                end, { desc = "prev git hunk" })
                -- Toggles
                map("n", "<leader>tb", gitsigns.toggle_current_line_blame, { desc = "toggle git blame" })
                map("n", "<leader>tD", gitsigns.preview_hunk_inline, { desc = "toggle git show deleted" })
            end,
        },
    },
}
