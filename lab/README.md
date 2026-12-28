# Laboratório privado do Chess Tower

Execute no PowerShell a partir da raiz, com LÖVE 11.5 e Stockfish instalados em `tools` pelo setup do projeto. Os arquivos daqui ficam fora do jogo distribuído.

```powershell
.\lab\run.ps1 -Name verificacao -Suite calibration,chess,tokens -Frames
.\lab\run.ps1 -Name interface -Visual
.\lab\run.ps1 -Name campanha -Suite colecao
.\lab\run.ps1 -Name especialista -Suite mestre
.\lab\run.ps1 -Name evolucoes -Suite rotas -Frames
.\lab\run.ps1 -Name mercado -Suite economy
.\lab\run.ps1 -Name confronto -Suite duel -Frames
```

## Isolamento

O executor cria uma área de trabalho Win32 com nome aleatório, sem acesso de troca. Inicia o processo sem console, suspenso e com prioridade ociosa. Antes de liberá-lo, coloca-o num Job Object que encerra também os filhos quando o trabalho termina. Falhas interrompem o teste. O limite padrão é 300 segundos reais, configurável com `-TimeoutSeconds`. Cada nome usa uma pasta em `build/lab`, um bloqueio de escrita e uma identidade LÖVE próprios. Use nomes diferentes para execuções concorrentes e para manter os registros anteriores. A cópia é atualizada por cima e arquivos antigos podem permanecer. Para uma captura limpa use um nome inédito.

Áudio e síntese de som são desativados antes da inicialização. O Windows mantém seu volume. Por padrão nenhum módulo de janela, gráficos ou entrada é carregado. O modo `-Visual` executa o roteiro de interface completo na área privada, após conferir o nome do desktop, com a saída de volume simulada. Use os PNGs em `captures` para inspecionar telas. O modo `-Frames` nos perfis calibration, rotas, duel e novato cria tabuleiros PNG com as peças do jogo e um índice de FEN, relógios e lances em `captures/frames.tsv`. Essas imagens mostram posições e deixam de fora os indicadores de efeitos.

## Tempo e medição

`pace.lua` agenda os eventos das partidas com prazos absolutos a 100×. O perfil chama `clock:advance(segundos)` antes de consumir o mesmo intervalo no relógio do jogo ou no árbitro TCP. Atrasos anteriores descontam das próximas esperas. O laboratório registra a razão real em linhas CLOCK de `console.log`. A calibração confere a troca de lado e 150 segundos simulados em cerca de 1,5 segundo. Busca, planejamento de movimentos especiais, inicialização, gravação de PNG e espera por decisões externas levam tempo real. Medições de interface e testes unitários usam o tempo normal. O perfil interativo reinicia a medição após cada decisão externa.

Os perfis limitam o trabalho do Stockfish por nós. Isso muda a força efetiva e não serve para validar Elo. Seeds repetem parte dos sorteios, sem garantir partidas idênticas. Use os registros SAN, UCI e FEN para comparar posições. O log termina com `LAB OK` em caso de sucesso.

## Perfis

- **colecao** joga quatro campanhas com decisões de captura simples contra busca de 350 nós.
- **mestre** joga duas campanhas e dois ensaios dirigidos. `CT_NODES` controla a busca, padrão 600. O padrão separa as buscas de cada cor, como nas duas séries originais. `CT_TWO_ENGINES=0` compartilha um processo de Stockfish entre os lados para diagnóstico.
- **rotas** força pares de tokens e ofertas em quatro sequências de três partidas. Verifica compra, evolução, uso e restauração de saves. **economy** mede 72 mil aberturas isoladas, 24 mil por tamanho. **ofertas** compara as mesmas lojas com políticas de gasto distintas usando o histórico em `playtests/v0.2.5/campanhas.txt`.
- **impacto** joga 30 pares de partidas com inversão de cores. A variável `CT_IMPACT` aceita `control`, `warning`, `copy`, `hammer` ou `release` (padrão). Os quatro primeiros modos são comparações locais. Os resultados variam com as buscas.
- Para verificar um ZIP recém-gerado em desktop privado, rode `.\lab\run.ps1 -Package .\dist\Chess-Tower-win64.zip` após o build. O teste confere a cópia do jogo embutida nos dois executáveis e testa as regras pelo executável de console.
- **duel** usa dois clientes e o árbitro TCP em loopback, 12 etapas, cartas emprestadas e vidas repostas. Use variáveis de ambiente locais ao processo PowerShell. `CT_SWAP=1` troca as cores e `CT_ADAPT=1` ativa as duas mudanças propostas pelos jogadores nas etapas 4 e 12. Por padrão ambas ficam desligadas. `FROM_STAGE` e `TO_STAGE` limitam o intervalo, com checkpoints do mesmo nome necessários para retomar.
- **novato** espera decisões em linhas ASCII de `build/lab/<nome>/input.txt`. A cada AGUARDO acrescente um lance UCI como `e2e4`, `use 1 e7`, `auto 3` ou `auto` até o fim do jogo. Na loja use `offers 1`, `packs 1`, `take 1`, `skip`, `token`, `mail 1`, `reroll`, `sell jokers 1`, `reserve 1` ou `next`. Use `fim` para encerrar. As entradas ficam na pasta e são relidas em uma repetição com o mesmo nome.

O laboratório isola tela, áudio e dados de jogo. Execute apenas scripts locais confiáveis. Ele não restringe permissões de sistema de código Lua arbitrário.

## Repetir o balanceamento da v0.2.7

```powershell
.\lab\run.ps1 -Name regras027 -Suite infection,response_net,pack_variety
.\lab\run.ps1 -Name ataques027 -Suite linhas027
.\lab\run.ps1 -Name loja027 -Suite pacotes027
$env:CT_COUNT='120'
try { .\lab\run.ps1 -Name torres027 -Suite campanhas027 -TimeoutSeconds 1800 }
finally { Remove-Item Env:CT_COUNT }
```

- **linhas027** percorre as respostas iniciais, espelha as cores e compara conversão imediata, limite de uma por rodada e regra de resposta. Registra todas as opções de mate em UCI. Na regra publicada, o Stockfish joga até a primeira resolução e a resposta. Os modelos de comparação ficam restritos ao processo do teste.
- **pacotes027** abre 72.000 pacotes. Alterna quatro critérios de escolha, vende em ordens diferentes e confere retomada, saldo compartilhado e a visita seguinte. Para reproduzir o controle no PowerShell 7, use um diretório novo sob a pasta ignorada de testes.

```powershell
New-Item -Type Directory -Path build/lab/controle026
git show v0.2.6:src/shop.lua | Set-Content build/lab/controle026/control_shop.lua -Encoding utf8NoBOM
$env:CT_CONTROL_SHOP='1'
try { .\lab\run.ps1 -Name controle026 -Suite pacotes027 }
finally { Remove-Item Env:CT_CONTROL_SHOP }
```

- **campanhas027** procura o conjunto viral nas lojas reais. A primeira semente é 270000 mais `CT_FIRST` (padrão 1). A amostra publicada usou três lotes de 40 campanhas iniciados em 1, 41 e 81. O primeiro lote também executou dez pares de aberturas nas duas cores. Em cada posição, duas continuações usam o mesmo save e centros diferentes para a cópia do Terremoto. Use `CT_CENTERS=0` para omitir os duelos e `CT_COUNT=0` para omitir as campanhas.
