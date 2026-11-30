return {
    {
        "OXY2DEV/markview.nvim",
        lazy = false,
        priority = 49,
        dependencies = {
            "saghen/blink.cmp",
        },
        opts = {},
    },
    {
        dir = "~/repos/GitHub/nvim/tablamd.nvim",
        name = "tablamd.nvim",
        ft = "markdown",
        cmd = "TablaMd",
        opts = {
            max_width = 80,
        },
    },
}
