return {
    {
        -- Autopairs
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        opts = {},
    },
    {
        -- Indent line
        "lukas-reineke/indent-blankline.nvim",
        main = "ibl",
        opts = {},
    },
    {
        -- Better Around/Inside textobjects
        --
        -- Examples:
        --  - va)  - [V]isually select [A]round [)]paren
        --  - yiq  - [Y]ank [I]nside [Q]uote
        --  - ci'  - [C]hange [I]nside [']quote
        "nvim-mini/mini.ai",
        opts = {
            n_lines = 500,
            -- Leave `an`/`in` to Neovim's node selection
            mappings = { around_next = "", inside_next = "" },
        },
    },
    {
        -- Add/delete/change surroundings (brackets, quotes, etc.)
        --
        -- - ysiw) - add parens around word
        -- - ds'   - delete quotes
        -- - cs)'  - change parens to quotes
        "kylechui/nvim-surround",
        version = "^4.0.0",
        event = "VeryLazy",
    },
    {
        "nvim-mini/mini.align",
        opts = {},
    },
    {
        "nmac427/guess-indent.nvim",
        opts = {},
    },
}
