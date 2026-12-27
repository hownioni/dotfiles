#!/usr/bin/env bash

if [[ -e "$HOME/Documents/cuentas/cuentas" ]] && [[ ! -L "$HOME/.local/bin/cuentas" ]]; then
	ln -s "$HOME/Documents/cuentas/cuentas" "$HOME/.local/bin/cuentas"
fi
