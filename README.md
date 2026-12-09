# Truco Maldito

Truco em pixel art num bar sombrio, feito em Godot 4.7. Quatro rivais, moedas, loja de truques sujos
e uma bandeja de copos onde um tem veneno: perdeu mão trucada, bebe.

Modos: campanha, duelo avulso, clássico por pontos, aula, dupla 2x2 com sinais e online
(gaúcho, paulista e mineiro).

## Jogar

Versão web: pasta `docs/` (GitHub Pages).

**Online:** os dois abrem o link do jogo. Um vai em Online > Criar sala e passa o código de 4 números;
o outro vai em Online > Entrar e digita o código. A conexão é direta entre os navegadores (PeerJS).

## Gerar de novo

```
python3 ferramentas/web_pages.py docs
```

Testes: `godot --headless --path . -s testes/rodar_testes.gd`. Mais detalhes em `PROGRESSO.md`.
