# Testes locais do Chess Tower

Ao testar no Windows, use `.\lab\run.ps1` na raiz. O jogador pediu para evitar janelas, áudio e interrupções. O laboratório usa uma área de trabalho privada, sem áudio, e relógio de partidas a 100×. Para ver a interface use `-Visual` e inspecione as capturas em `build/lab/<nome>/captures`. Para partidas sem interface há `-Frames` nos perfis compatíveis. Veja [lab/README.md](lab/README.md).

Não inicie o jogo, o executável portátil ou o LÖVE diretamente para testar. Se o isolamento falhar, corrija o laboratório antes de rodar. Preserve os saves, o volume, o foco e o ambiente do jogador.
