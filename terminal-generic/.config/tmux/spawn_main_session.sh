#!/usr/bin/env sh

# https://sipb.mit.edu/doc/safe-shell/
set -euf -o pipefail

SESSION_NAME="main_stuff"

# Noting down idx because I probably want to change them lol
# 1: vpn+coffee
# 2: nix0
# x: shell
# y: nv

if ! tmux has-session -t "$SESSION_NAME" &> /dev/null; then
	tmux new-session -c ~ -s "$SESSION_NAME" -d

	# -k to destroy the default window 1
	tmux neww -c ~/vpn/ -n "VPN+☕️" -t "$SESSION_NAME:1" -k
	# using send-keys to workaround not being able to run commands lol
	#  = enter+clear
	tmux send-keys "print -s 'sudo wg-quick up ./laptop.conf'; print -s 'sudo wg-quick down ./laptop.conf';"
	tmux send-keys Up Up
	tmux splitw -h -c ~
	tmux send-keys "print -s 'nslookup google.com';"
	tmux send-keys Up
	tmux splitw -v -c ~
	tmux send-keys "print -s 'caffeinate -disu';"
	tmux send-keys Up

	tmux neww -c ~/.config/nix-darwin/ -n "nix0" -t "$SESSION_NAME:2"
	tmux send-keys "print -s 'nvim flake.nix';"
	tmux send-keys Up
	tmux splitw -h
	# Dupe basically "ensures" that you can't easily get out of the command, is cool sometimes
	tmux send-keys "print -s 'darwin-rebuild switch --flake ~/.config/nix-darwin';"
	tmux send-keys "darwin-rebuild switch --flake ~/.config/nix-darwin"

	tmux neww -c ~ -n "shell"
	tmux send-keys "nvim .zshrc"

	tmux neww -c ~/.config/nvim/ -n "nv"
	tmux send-keys "nvim init.lua"

	# Since it's setup anyway, let's do it
	tmux attach-session -t "$SESSION_NAME"
else
	tmux attach-session -t "$SESSION_NAME"
fi
