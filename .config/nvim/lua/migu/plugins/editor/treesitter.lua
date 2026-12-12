-- nvim-treesitter `main` branch: it only installs parsers and queries (needs
-- tree-sitter-cli from pacman). Highlighting is Neovim's own, started per
-- buffer below; incremental selection is built in (v_an / v_in).
local ensure_installed = {
    "bash",
    "bibtex",
    "c",
    "cpp",
    "diff",
    "gitignore",
    "haskell",
    "html",
    "java",
    "javascript",
    "json",
    "ledger",
    "lua",
    "luadoc",
    "markdown",
    "markdown_inline",
    "python",
    "query",
    "toml",
    "vim",
    "vimdoc",
    "yaml",
}
-- vimtex does LaTeX highlighting.
local ignore_install = { latex = true }

return {
    {
        "nvim-treesitter/nvim-treesitter",
        lazy = false,
        build = ":TSUpdate",
        dependencies = { "OXY2DEV/markview.nvim" },
        keys = {
            { "<leader>nn", "van", mode = "n", remap = true, desc = "select treesitter node" },
            { "<leader>nn", "an", mode = "x", remap = true, desc = "expand to parent node" },
            { "<leader>nd", "in", mode = "x", remap = true, desc = "shrink to child node" },
        },
        config = function()
            local ts = require("nvim-treesitter")
            ts.install(ensure_installed)

            local available = {}
            for _, lang in ipairs(ts.get_available()) do
                available[lang] = true
            end

            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("migu-treesitter", { clear = true }),
                callback = function(ev)
                    local lang = vim.treesitter.language.get_lang(ev.match)
                    if not lang or ignore_install[lang] then
                        return
                    end
                    if pcall(vim.treesitter.start, ev.buf, lang) then
                        return
                    end
                    -- auto_install: fetch a known parser the first time its filetype opens.
                    if available[lang] then
                        ts.install(lang):await(vim.schedule_wrap(function()
                            if vim.api.nvim_buf_is_valid(ev.buf) then
                                pcall(vim.treesitter.start, ev.buf, lang)
                            end
                        end))
                    end
                end,
            })
        end,
    },
}
