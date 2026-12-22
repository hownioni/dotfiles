return {
    {
        "nvim-mini/mini.snippets",
        event = "InsertEnter",
        version = false,
        dependencies = "rafamadriz/friendly-snippets",
        opts = function()
            local gen_loader = require("mini.snippets").gen_loader

            -- Adjust language patterns
            local latex_patterns = { "my-latex/**/*.json", "**/my-latex.json" }
            local lang_patterns = {
                tex = latex_patterns,
                plaintex = latex_patterns,
                -- Recognize special injected language of markdown tree-sitter parser
                markdown_inline = { "markdown.json" },
            }

            return {
                snippets = {
                    gen_loader.from_lang({ lang_patterns = lang_patterns }),
                },
            }
        end,
    },
    {
        "saghen/blink.cmp",
        event = "VimEnter",
        version = "1.*",
        dependencies = {
            -- Snippet Engine
            "nvim-mini/mini.snippets",
            "folke/lazydev.nvim",
            {
                "micangl/cmp-vimtex",
                dependencies = {
                    "saghen/blink.compat",
                    version = "*",
                    lazy = true,
                    opts = {},
                },
            },
        },
        ---@module 'blink.cmp'
        ---@type blink.cmp.Config
        opts = {
            keymap = {
                preset = "default",
                -- in a table (tablamd.nvim), <Tab>/<S-Tab> move between cells
                -- when there's no snippet to jump in
                ["<Tab>"] = {
                    "snippet_forward",
                    function()
                        return package.loaded.tablamd and require("tablamd").try("next_cell")
                    end,
                    "fallback",
                },
                ["<S-Tab>"] = {
                    "snippet_backward",
                    function()
                        return package.loaded.tablamd and require("tablamd").try("prev_cell")
                    end,
                    "fallback",
                },
            },
            snippets = { preset = "mini_snippets" },
            completion = {
                accept = {
                    auto_brackets = {
                        kind_resolution = {
                            blocked_filetypes = { "tex" },
                        },
                    },
                },
                menu = {
                    draw = {
                        columns = {
                            { "label", "label_description", gap = 1 },
                            { "kind_icon", "kind", gap = 1 },
                            { "source_name" },
                        },
                        components = {
                            source_name = {
                                text = function(ctx)
                                    return "[" .. ctx.source_name .. "]"
                                end,
                            },
                        },
                    },
                    auto_show = false,
                },
                documentation = {
                    auto_show = true,
                    auto_show_delay_ms = 500,
                },
                ghost_text = {
                    enabled = true,
                    show_with_menu = false,
                },
            },
            signature = { enabled = true },
            fuzzy = {
                implementation = "prefer_rust_with_warning",
                sorts = {
                    "exact",
                    "score",
                    "sort_text",
                },
            },
            cmdline = {
                sources = function()
                    local type = vim.fn.getcmdtype()
                    if type == ":" or type == "@" then
                        return { "cmdline" }
                    end
                    if type == "/" or type == "?" then
                        return { "buffer" }
                    end
                    return {}
                end,
            },
            sources = {
                default = { "lsp", "path", "snippets", "buffer", "c23" },
                per_filetype = {
                    lua = { inherit_defaults = true, "lazydev" },
                    tex = { inherit_defaults = true, "vimtex" },
                },
                providers = {
                    lazydev = {
                        name = "LazyDev",
                        module = "lazydev.integrations.blink",
                        -- make lazydev completions top priority
                        score_offset = 100,
                    },
                    vimtex = {
                        name = "VimTeX",
                        module = "blink.compat.source",
                        score_offset = 100,
                        fallbacks = { "buffer" },
                    },
                    buffer = {
                        score_offset = -10,
                    },
                    c23 = {
                        name = "C23",
                        module = "migu.blink.c23",
                        enabled = function()
                            return vim.bo.filetype == "c"
                        end,
                        score_offset = 0,
                    },
                },
            },
            appearance = { nerd_font_variant = "mono" },
        },
        opts_extend = { "sources.default" },
        config = function(_, opts)
            require("blink.cmp").setup(opts)

            -- blink 1.10.2 bug: % or # in an input() prompt crashes filename-modifier completion (fixed on main by #2698).
            local cmdline_utils = require("blink.cmp.sources.cmdline.utils")
            local contains_filename_modifiers = cmdline_utils.contains_filename_modifiers
            cmdline_utils.contains_filename_modifiers = function(...)
                if vim.fn.getcmdtype() == "@" then
                    return false
                end
                return contains_filename_modifiers(...)
            end
        end,
    },
}
