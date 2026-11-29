# dotfiles

## Restaurer

```sh
git clone https://github.com/elomkdn/dotfiles.git ~/Projets/dotfiles
mkdir -p ~/.config/fastfetch
ln -sf ~/Projets/dotfiles/fastfetch/config.jsonc ~/.config/fastfetch/config.jsonc
```

### Starship (preset catppuccin-powerline)

```sh
ln -sf ~/Projets/dotfiles/starship/starship.toml ~/.config/starship.toml
echo 'starship init fish | source' >> ~/.config/fish/config.fish
echo 'eval "$(starship init zsh)"' >> ~/.zshrc
```

### Empreinte digitale (XPS 15 9500)

Pilote du lecteur Goodix, fprintd, écran de verrouillage et sudo :
[fingerprint/README.md](fingerprint/README.md), et un script qui fait tout :

```sh
~/Projets/dotfiles/fingerprint/setup-fingerprint.sh
```

### Claude Code (Lagoon)

Thème de couleurs, barre de statut et mod « lagoon » (poisson à côté du spinner, accueil,
bulles sur les appels d’outils), aux couleurs de Lagoon et du widget Bowl.

```sh
ln -sfn ~/Projets/dotfiles/claude-code/themes ~/.claude/themes
ln -sf ~/Projets/dotfiles/claude-code/statusline-lagoon.sh ~/.claude/statusline-lagoon.sh
```

Puis les réglages de `claude-code/settings.json` (thème, barre de statut, 161 verbes du
spinner, mod) fusionnés dans `~/.claude/settings.json`, le chemin du mod en absolu :

```sh
jq -s '.[0] * .[1] | .env.CLAUDE_CODE_PLUGIN_DIRS |= sub("^~"; env.HOME)' \
  ~/.claude/settings.json ~/Projets/dotfiles/claude-code/settings.json > /tmp/claude-settings.json &&
  mv /tmp/claude-settings.json ~/.claude/settings.json
```

La barre de statut demande `jq` et une police Nerd Font.

#### Le mod seul

Pour installer seulement le mod « lagoon », sans cloner ce dépôt, dans une session Claude Code :

```
/plugin install lagoon --marketplace elomkdn/dotfiles
```

Répondre `y` pour ajouter la source, puis choisir la portée (utilisateur, la première). Depuis un
shell : `claude plugin install lagoon --marketplace elomkdn/dotfiles`. Dans l’application de
bureau, où `/plugin` n’existe pas : + à côté de la zone de saisie, Plugins, Add marketplace avec
`elomkdn/dotfiles`, puis Add plugin.

Le mod va avec le thème `custom:lagoon` ci-dessus, mais marche sans.
