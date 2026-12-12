-- Notes vaults (.marksman.toml + _pandoc/): <localleader>n keymaps, :NotaBuscar,
-- :NotaRenombrar, :NotaMover. See lua/migu/notas.lua.
require("migu.notas").setup()

return {
    {
        "OXY2DEV/markview.nvim",
        lazy = false,
        priority = 49,
        dependencies = {
            "saghen/blink.cmp",
        },
        opts = {
            markdown_inline = {
                -- Obsidian ==highlights==: pandoc prints them literally, and markview read
                -- grid-table header borders (+===+===+) as highlighted "+".
                highlights = { enable = false },
            },
        },
    },
    {
        dir = "~/repos/GitHub/nvim/tablamd.nvim",
        name = "tablamd.nvim",
        ft = "markdown",
        cmd = "TablaMd",
        opts = {
            max_width = 80,
            render = true, -- box-drawing view of grid tables (\tr toggles)
        },
    },
}
